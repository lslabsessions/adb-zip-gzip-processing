# Working with ZIP and GZIP files in Oracle Autonomous Database

This lab explores two reasons to use compression when transferring files: reducing the number of bytes to send and packaging several files in a single delivery. I used PL/SQL in Oracle Autonomous Database to compress and decompress CSV files with GZIP, then created a ZIP archive, listed its contents and extracted individual files. I measured file sizes and compression times and checked that the recovered bytes matched the originals.

## Environment and sample data

I used Oracle Autonomous AI Database 26ai with Oracle APEX 26.1 for this lab. The GZIP scripts use `UTL_COMPRESS`, a built-in Oracle Database package that is also available on-premises and works independently of Oracle APEX. The ZIP scripts use `APEX_ZIP`, which is supplied with Oracle APEX.

Oracle APEX is included with Oracle Autonomous AI Database Serverless, so I could use APEX_ZIP directly in this lab. Whenever possible, I prefer to use components that are already available in the database. On an on-premises Oracle Database without APEX, Anton Scheffer’s [as_zip](https://github.com/antonscheffer/as_zip) package is a practical alternative when the only requirement is to create and extract ZIP files in PL/SQL.

Script 001 creates `ZIP_GZIP_LAB_FILES` and inserts a four-row CSV. Script 003 generates a second CSV with 100,000 rows. Customer IDs vary, while names, countries and status values repeat. Both CSVs contain test data. The scripts read and write BLOBs directly in the database.

## Scripts

| Script | Operation |
|---|---|
| [001_prepare_zip_gzip_lab.sql](scripts/001_prepare_zip_gzip_lab.sql) | Create the table and insert the small CSV. |
| [002_compress_gzip.sql](scripts/002_compress_gzip.sql) | Compress the small CSV at level 6. |
| [003_load_demo_files.sql](scripts/003_load_demo_files.sql) | Generate the larger CSV. |
| [004_compress_gzip_large.sql](scripts/004_compress_gzip_large.sql) | Compress the larger CSV at level 6. |
| [005_decompress_gzip_and_verify.sql](scripts/005_decompress_gzip_and_verify.sql) | Restore the large CSV and compare its bytes with the original. |
| [006_compare_gzip_quality_levels.sql](scripts/006_compare_gzip_quality_levels.sql) | Measure compression time and size at levels 1, 6 and 9. |
| [007_create_single_file_zip.sql](scripts/007_create_single_file_zip.sql) | Create a ZIP containing the small CSV. |
| [008_create_multi_file_zip.sql](scripts/008_create_multi_file_zip.sql) | Create a ZIP with both CSVs and list its entries. |
| [009_extract_one_zip_entry.sql](scripts/009_extract_one_zip_entry.sql) | Extract the large CSV by name and verify its contents. |
| [010_extract_all_zip_entries.sql](scripts/010_extract_all_zip_entries.sql) | Extract and verify each file in the archive. |

## GZIP results

At level 6, the 143-byte CSV became a 139-byte GZIP file. The larger CSV went from 3,850,041 to 249,142 bytes. Repeated values in the larger CSV give the compressor more opportunities to save space. Both file size and content varied in this test.

| Level | GZIP bytes | Size reduction | Compression time (s) |
|---:|---:|---:|---:|
| 1 | 295,978 | 92.31% | 0.01 |
| 6 | 249,142 | 93.53% | 0.03 |
| 9 | 249,142 | 93.53% | 0.11 |

Script 006 timed the call to `LZ_COMPRESS` on the same large BLOB once per level, before inserting the result. Levels 6 and 9 produced the same size. In this run level 9 took another 0.08 seconds. These elapsed times have a resolution of 0.01 seconds. [Times](screenshots/006_gzip_quality_times_comparison.jpg) · [Sizes](screenshots/007_gzip_quality_sizes_comparison.jpg)

After `LZ_UNCOMPRESS`, the restored BLOB contained 3,850,041 bytes. `DBMS_LOB.COMPARE` returned zero when compared with the original. [GZIP verification](screenshots/005_gzip_decompression_content_check.jpg)

## ZIP creation and extraction

I added each source BLOB with `APEX_ZIP.ADD_FILE` and called `FINISH` once after the last entry. The small CSV alone produced a 253-byte ZIP. With both CSVs, the ZIP occupied 249,491 bytes.

`GET_DIR_ENTRIES` returned the name and uncompressed length of each entry before extraction. Script 009 selected the large CSV by name from that collection and passed its record to `GET_FILE_CONTENT`. Script 010 iterated over the same collection and compared each extracted BLOB with the corresponding source. Both comparisons returned identical content.

![Both CSVs listed with their original sizes](screenshots/009_multi_file_zip_entries.jpg)

![Both extracted CSVs match their originals](screenshots/011_all_zip_entries_verified.jpg)

### Compatibility with earlier APEX releases

Older examples use `GET_FILES` to list names and call `GET_FILE_CONTENT(p_zipped_blob => l_zip, p_file_name => l_name)`. APEX 26.1 marks both `GET_FILES` and that signature of `GET_FILE_CONTENT` as deprecated. The scripts use `GET_DIR_ENTRIES` and the signature with `p_dir_entry`. This API was already available in APEX 24.1.

## What the tests showed

- **A small file can grow when archived.** The 143-byte CSV became 139 bytes with GZIP and 253 bytes in a single-file ZIP. ZIP stores headers and an index with details such as the file name, sizes and checksum. For this small CSV, that overhead outweighed the space saved by compression, leaving the ZIP 110 bytes larger than the original. For a delivery containing only this CSV, sending the original would avoid a compression step for very little potential saving.
- **The repeated values in the larger CSV made compression worthwhile in terms of bytes saved.** At level 6, GZIP reduced the 100,000-row export by 93.53%. Level 9 produced exactly the same size and took longer in this run (0.11 s versus 0.03 s). Transfer time itself was not measured.
- **ZIP kept both exports together while allowing selective extraction.** I listed both CSVs inside the ZIP without extracting them. I then extracted one CSV by name and, in a separate test, extracted both in a loop. Each extracted CSV matched its original byte for byte.

## Oracle documentation

- [UTL_COMPRESS](https://docs.oracle.com/en/database/oracle/oracle-database/26/arpls/UTL_COMPRESS.html)
- [APEX_ZIP in APEX 26.1](https://docs.oracle.com/en/database/oracle/apex/26.1/aeapi/APEX_ZIP.html)
