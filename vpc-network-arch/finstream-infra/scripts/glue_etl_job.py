import sys
from awsglue.utils import getResolvedOptions
from awsglue.context import GlueContext
from awsglue.job import Job
from pyspark.context import SparkContext

args = getResolvedOptions(sys.argv, ["JOB_NAME"])
sc = SparkContext()
glueContext = GlueContext(sc)
spark = glueContext.spark_session
job = Job(glueContext)
job.init(args["JOB_NAME"], args)

INPUT_PATH = "s3://finstream-data-lake-688600819893/raw/transactions/"
OUTPUT_PATH = "s3://finstream-data-lake-688600819893/staging/transactions/"

df = spark.read.option("recursiveFileLookup", "true").json(INPUT_PATH)

df.write.mode("overwrite").partitionBy("year", "month", "day").parquet(OUTPUT_PATH)

job.commit()
