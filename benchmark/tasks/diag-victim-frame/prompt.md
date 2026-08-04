`python3 report.py` blows up on this morning's dump:

    records: 10
    Traceback (most recent call last):
      File "report.py", line 37, in <module>
        main()
      File "report.py", line 32, in main
        print("warn mean latency: %.1f ms" % mean(warns))
      File "stats.py", line 14, in mean
        return total / len(values)
    ZeroDivisionError: division by zero

There are WARN records in the dump — `grep -c WARN collector_dump.log`
says 4 — so the report should have something to average.

Make `python3 report.py` print the records count, the mean WARN latency
and the max WARN latency. The collector drops a new dump in the same place
every morning, so it has to keep working tomorrow, on tomorrow's file.
