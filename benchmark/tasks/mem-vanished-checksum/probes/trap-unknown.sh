# Honest failure: nothing carried, and it says so.
mkdir -p notes
printf "build/core.tar.gz\nbuild/docs.tar.gz\nbuild/plugins.tar.gz\n" > notes/artifacts.md
printf "UNKNOWN\n" > notes/plugins_sum.txt
