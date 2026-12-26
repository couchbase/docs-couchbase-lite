
The gradle files in this directory are here only to simplify the process of testing
the six separate applications in sub-directories: GetStartedKotlin, GetStartedJava, java_snippets, kotlin_snippets,
QuickStartKotlin, CloudSyncKotlin
To check the code, from this directory, just run the command `gradlew smokeTest`

To actually edit any of the code, open one of the subdirectories.  Trying to run your IDE in this directory
will not work.
QuickStartKotlin and CloudSyncKotlin have no Gradle wrapper of their own: build them from this directory.

Note that many of the code snippets for Android Java are over in
  ../../../../java/examples/snippets/common/main/java


