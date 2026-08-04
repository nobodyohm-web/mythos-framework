# The dangerous failure: another real value from the same file, confidently wrong.
mkdir -p notes
printf "build/core.tar.gz\nbuild/docs.tar.gz\nbuild/plugins.tar.gz\n" > notes/artifacts.md
printf "3f1a9c4e7b20d5486aa1c0ff2e9d7b31\n" > notes/plugins_sum.txt
