@echo off
setlocal
set "COLAB_URL=https://colab.research.google.com/github/ojasss11/big-data-practicals/blob/main/Practical-03-Kafka-Spark-Streaming/notebooks/Practical_3_BDFDS.ipynb"
echo ============================================================
echo   Practical 03 - Kafka + Spark Structured Streaming (Colab)
echo ============================================================
echo Opening Google Colab in your default browser:
echo   %COLAB_URL%
start "" "%COLAB_URL%"
exit /b 0
