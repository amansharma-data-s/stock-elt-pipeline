from prefect.client.schemas.schedules import CronSchedule

from pipeline import daily_pipeline

if __name__ == "__main__":
    daily_pipeline.serve(
        name="daily-stock-pipeline",
        schedule=CronSchedule(cron="0 7 * * 2-6", timezone="Asia/Kolkata"),
    )
