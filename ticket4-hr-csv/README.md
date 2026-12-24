# Ticket 4 — "HR sent a spreadsheet and it is a disaster"

## 1. What was asked

> From: Aliya B. (HR)
> Subject: staff list
>
> Attached is our staff list. I need it by department with totals, and
> some people are in there twice I think. Also the names look strange
> in some places. Could you just clean it up? We will need this every
> month from now on.

## 2. What was actually needed

**"Just clean it up" is a one-off, but the real job is a tool.** The last sentence
("every month from now on") means the same job will be repeated with new exports.
So the deliverable is a parameterised script that anybody can run, not a cleaned file.

**Where the request is wrong or imprecise**
- "The names look strange in some places" suggests a few typos. In reality the whole
  file is not UTF-8: it is Windows-1251 with CRLF line endings and `;` as the separator.
  Read without the right encoding, every Cyrillic letter turns into a question mark.
  Read as Windows-1251, Russian text is correct, but the Kazakh letters are not, because
  the export stored them in the place of other Cyrillic characters
  (for example "Ќасымова Јлия" instead of "Қасымова Әлия"). So the "strange names" are an
  encoding problem of the whole export, not bad data entry.
- "Some people are in there twice I think" was not true for this file: no duplicate
  emails, no repeated employee ids, no empty fields. The assumption was wrong for this export,
  but the script still has to handle duplicates because a future export may have them.
- "By department with totals" does not say in what form. HR is non-technical, so I assumed
  a readable HTML report (and a CSV for Excel), as the ticket asks.

**What the request left out, and what I would have asked Aliya**
1. How do you define "the same person twice"? Same email, same name, same employee number?
   *Assumed:* same email, compared case-insensitively; the first row is kept.
2. Which fields are required? *Assumed:* employee id, name, department, email and hire date.
3. What should happen with a row that cannot be repaired? *Assumed:* it is never dropped;
   it stays in the clean CSV with Status = FLAGGED and a reason, and is counted in the summary.
4. Are department names meant to be merged when they differ only in case?
   *Assumed:* yes, "отдел продаж" and "Отдел продаж" are one department.
5. Will the next exports come from the same system, in the same encoding and column order?
   *Assumed:* yes, the columns are read by position and the script detects UTF-8 or Windows-1251.
6. Which date format does HR want? *Assumed:* yyyy-MM-dd in the clean CSV (unambiguous).
7. Is the list confidential? It contains names and emails. *Assumed:* the files stay inside HR,
   so nothing is sent anywhere by the script.

## 3. What I did

1. Installed and checked PowerShell 7 on macOS:

       pwsh --version

2. Created the folder and kept the file as received in `input/staff-raw.csv`
   (copied from the download, never opened or saved in Excel):

       mkdir -p tickets/ticket4-hr-csv/input tickets/ticket4-hr-csv/output tickets/ticket4-hr-csv/evidence
       cp ~/Downloads/staff-broken.csv input/staff-raw.csv

3. Inspected the file. `head` showed question marks, `file` reported extended ASCII with CRLF:

       head -n 15 input/staff-raw.csv
       file input/staff-raw.csv

4. Found the encoding. Decoding as Windows-1251 fixed Russian text but not Kazakh letters:

       iconv -f cp1251 -t utf-8 input/staff-raw.csv | head -n 12

5. Checked the data for problems: trailing/double spaces (none), repeated emails (none),
   and which non-standard letters occur (Ќ ќ Ј ј ў Є Ґ ґ Ї ї ѕ and later Ћ):

       iconv -f cp1251 -t utf-8 input/staff-raw.csv | grep -oE 'Ќ|ќ|Ј|ј|Ў|ў|Є|є|Ґ|ґ|Ї|ї|Ѕ|ѕ|Џ|џ' | sort | uniq -c

6. Wrote `Build-StaffReport.ps1` with the header from section 5.4 of the ticket, mandatory
   `-InputPath` and `-OutputDir`, and the missing-file check (message + `exit 1`).
   Decisions and reasons:
   - Encoding is detected (strict UTF-8 first, then Windows-1251), not hard-coded, so the script
     keeps working if HR one day exports UTF-8.
   - The Kazakh letters are repaired with a table of code points. The script contains no
     Cyrillic characters, so it cannot break on a machine with another code page.
   - Columns are read by position, because the header is Cyrillic and may change.
   - The CSV is written as UTF-8 with BOM and `;` so Excel opens it correctly.
   - Unrepairable rows are flagged, not removed, as required.

7. Ran it on the real file and checked the names:

       pwsh -File ./Build-StaffReport.ps1 -InputPath ./input/staff-raw.csv -OutputDir ./output
       grep -nE 'Ќ|ќ|Ј|ј|Ў|ў|Є|є|Ґ|ґ|Ї|ї|Ѕ|ѕ|Ћ|ћ|Џ|џ' output/staff-clean.csv || echo "none left"

   Result: 25 rows in, 0 duplicates, 0 flagged, 25 rows out; no wrong letters left.

8. The real file turned out to be clean, so the duplicate and flagging logic was tested on a
   synthetic file (8 rows: a duplicate email in other case, extra spaces, mixed date formats,
   the impossible date 31.02, an empty name, department and email):

       pwsh -File ./Build-StaffReport.ps1 -InputPath /tmp/t4test/dirty.csv -OutputDir /tmp/t4test/out

   Result: 8 in, 1 duplicate removed, 4 flagged, 7 in the clean file; "отдел продаж" and
   "Отдел продаж" were merged into one department.

9. Produced the evidence files (help, bad path); a classmate ran the script on their own Windows 10 computer (PowerShell 7.7.1). Later I ran it from another folder and found a path bug (see section 5).

## 4. Evidence

- [evidence/get-help-output.txt](evidence/get-help-output.txt) — Get-Help works on my own script: synopsis, description, both parameters and the example are shown.
- [evidence/missing-file-error.txt](evidence/missing-file-error.txt) — a wrong path gives one clear error line and exit code 1, no stack trace.
- [evidence/run-on-another-machine.txt](evidence/run-on-another-machine.txt) — the script run by a classmate on their own Windows 10 computer (before the path fix from section 5).
- [input/staff-raw.csv](input/staff-raw.csv) — the file as received, unmodified.
- [output/staff-clean.csv](output/staff-clean.csv) and [output/staff-report.html](output/staff-report.html) — the two results.

## 5. What I would do differently

- I would check the encoding first. My first look at the file was `head`, which printed
  question marks, and only then did I find that it was Windows-1251. Running `file` and
  `iconv` right away would have saved time.
- The table of Kazakh letters was built from the names in this one file, so I cannot be sure
  it is complete. I would ask HR for the export settings (or an export in UTF-8) instead of
  repairing characters afterwards, and I would ask them to confirm the repaired names.
- I expected duplicates and dirty data, but the real file had none. I should have written the
  synthetic test file at the start, before the script, to test it against the problems the
  request described rather than the ones the file really had.
- My first version worked only from its own folder: .NET resolved relative paths against the wrong folder, so it failed elsewhere and still printed "Written:" with exit code 0. Fixed with absolute paths and `$ErrorActionPreference = "Stop"`. I would test from another folder from the start.
- Duplicates are matched by email only. I would ask HR whether the same person can have two
  addresses.
