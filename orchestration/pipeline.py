import os
import subprocess
import sys
from pathlib import Path

from prefect import flow, task

PROJECT_ROOT = Path(__file__).resolve().parent.parent
DBT_DIR = PROJECT_ROOT / "dbt_project"
DBT_EXE = Path(sys.executable).parent / ("dbt.exe" if os.name == "nt" else "dbt")


def run_command(command, cwd):
    result = subprocess.run(command, cwd=cwd, capture_output=True, text=True)
    print(result.stdout)
    if result.returncode != 0:
        print(result.stderr)
        raise RuntimeError(
            f"Command failed (exit code {result.returncode}): {' '.join(map(str, command))}"
        )


@task(retries=2, retry_delay_seconds=30)
def extract_api_prices():
    run_command([sys.executable, "extract/api_extractor.py"], cwd=PROJECT_ROOT)


@task(retries=1, retry_delay_seconds=30)
def dbt_run():
    run_command([str(DBT_EXE), "run"], cwd=DBT_DIR)


@task
def dbt_test():
    run_command([str(DBT_EXE), "test"], cwd=DBT_DIR)


@flow(log_prints=True)
def daily_pipeline():
    extract_api_prices()
    dbt_run()
    dbt_test()


if __name__ == "__main__":
    daily_pipeline()
