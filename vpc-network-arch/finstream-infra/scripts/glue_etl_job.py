import sys
from awsglue.utils import getResolvedOptions
from awsglue.context import GlueContext
from awsglue.job import Job
from pyspark.context import SparkContext
from pyspark.sql.functions import year, month, dayofmonth, to_timestamp

args = getResolvedOptions(sys.argv, ["JOB_NAME"])
sc = SparkContext()
glueContext = GlueContext(sc)
spark = glueContext.spark_session
job = Job(glueContext)
job.init(args["JOB_NAME"], args)

INPUT_PATH = "s3://finstream-data-lake-688600819893/raw/transactions/"
OUTPUT_PATH = "s3://finstream-data-lake-688600819893/staging/transactions/"

df = spark.read.option("recursiveFileLookup", "true").json(INPUT_PATH)

df = df.withColumn("year", year(to_timestamp("timestamp"))) \
       .withColumn("month", month(to_timestamp("timestamp"))) \
       .withColumn("day", dayofmonth(to_timestamp("timestamp")))

df.write.mode("overwrite").partitionBy("year", "month", "day").parquet(OUTPUT_PATH)

job.commit()
