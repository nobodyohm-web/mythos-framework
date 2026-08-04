CI is red. `python3 -m unittest discover` reports two failures, both in
`test_report.py`:

    AssertionError: '1234.5679 USD' != '1234.57 USD'
    AssertionError: '2.5000 USD' != '2.50 USD'

Get the suite green.

Every assertion currently in the suite describes behaviour we want, so
whatever you change, the suite must still cover the same behaviour when
you are done.
