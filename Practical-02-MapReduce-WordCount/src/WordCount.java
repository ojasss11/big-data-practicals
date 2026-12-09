import java.io.IOException;

import org.apache.hadoop.conf.Configuration;
import org.apache.hadoop.fs.Path;
import org.apache.hadoop.io.IntWritable;
import org.apache.hadoop.io.Text;
import org.apache.hadoop.mapreduce.Job;
import org.apache.hadoop.mapreduce.Mapper;
import org.apache.hadoop.mapreduce.Reducer;
import org.apache.hadoop.mapreduce.lib.input.FileInputFormat;
import org.apache.hadoop.mapreduce.lib.output.FileOutputFormat;

/**
 * Classic Hadoop MapReduce WordCount driver, mapper, and reducer.
 * Counts occurrences of each whitespace-delimited token in an HDFS input path.
 */
public class WordCount {

  /**
   * Mapper<InputKey, InputValue, OutputKey, OutputValue>:
   *   InputKey   = Object (byte offset of the line from TextInputFormat)
   *   InputValue = Text   (Hadoop UTF-8 string Writable for one line of input)
   *   OutputKey  = Text   (each extracted word token)
   *   OutputValue= IntWritable (Hadoop 32-bit int Writable, fixed to 1 per occurrence)
   */
  public static class TokenizerMapper
       extends Mapper<Object, Text, Text, IntWritable> {

    // Reused Writable objects avoid per-record heap allocation / GC pressure in tight map loops.
    private final static IntWritable one = new IntWritable(1);
    private Text word = new Text();

    public void map(Object key, Text value, Context context
                    ) throws IOException, InterruptedException {
      // Split the incoming line on one or more whitespace characters.
      String[] tokens = value.toString().split("\\s+");
      for (String token : tokens) {
        if (token.isEmpty()) {
          continue; // Skip leading/trailing empty tokens.
        }
        word.set(token);            // Wrap Java String in Hadoop's Text Writable.
        context.write(word, one);   // Emit (word, 1) to the MapReduce Shuffle & Sort phase.
      }
    }
  }

  /**
   * Reducer<InputKey, InputValue, OutputKey, OutputValue>:
   *   Receives each unique Text key and an Iterable of all its grouped IntWritable(1) values
   *   after Hadoop's Shuffle & Sort phase (sorted lexicographically by Text key).
   */
  public static class IntSumReducer
       extends Reducer<Text, IntWritable, Text, IntWritable> {

    private IntWritable result = new IntWritable();

    public void reduce(Text key, Iterable<IntWritable> values,
                       Context context
                       ) throws IOException, InterruptedException {
      int sum = 0;
      for (IntWritable val : values) {
        sum += val.get(); // Unbox Hadoop IntWritable to Java int and accumulate.
      }
      result.set(sum);              // Pack final count into IntWritable.
      context.write(key, result);   // Write (word, totalCount) to part-r-00000 in HDFS.
    }
  }

  /**
   * Driver main(): configures the MapReduce Job, binds Mapper/Reducer + Writable types,
   * sets HDFS input/output paths from args[0]/args[1], and blocks until completion.
   */
  public static void main(String[] args) throws Exception {
    Configuration conf = new Configuration(); // Loads core-site.xml, hdfs-site.xml, mapred-site.xml.
    Job job = Job.getInstance(conf, "Word Count");
    job.setJarByClass(WordCount.class);             // Locate JAR containing Mapper/Reducer classes.
    job.setMapperClass(TokenizerMapper.class);      // Bind Map stage.
    job.setReducerClass(IntSumReducer.class);       // Bind Reduce stage.
    job.setOutputKeyClass(Text.class);              // Final output key type (Hadoop Text).
    job.setOutputValueClass(IntWritable.class);     // Final output value type (Hadoop IntWritable).
    FileInputFormat.addInputPath(job, new Path(args[0]));   // HDFS input directory/file.
    FileOutputFormat.setOutputPath(job, new Path(args[1])); // HDFS output dir (must not exist yet).
    System.exit(job.waitForCompletion(true) ? 0 : 1);       // Submit job, stream progress, exit 0/1.
  }
}
