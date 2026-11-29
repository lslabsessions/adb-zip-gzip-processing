-- Extract one named entry and compare its bytes with the source CSV

DECLARE
    c_entry_name CONSTANT VARCHAR2(255) := 'customers_large.csv';
    l_zip        BLOB;
    l_entries    APEX_ZIP.T_DIR_ENTRIES;
    l_csv        BLOB;
BEGIN
    SELECT file_content INTO l_zip
    FROM zip_gzip_lab_files
    WHERE file_name = 'customers.zip';

    l_entries := APEX_ZIP.GET_DIR_ENTRIES(p_zipped_blob => l_zip);

    l_csv := APEX_ZIP.GET_FILE_CONTENT(
        p_zipped_blob => l_zip,
        p_dir_entry   => l_entries(c_entry_name)
    );

    INSERT INTO zip_gzip_lab_files (file_name, content_type, file_content)
    VALUES ('customers_large_from_zip.csv', 'text/csv', l_csv);

    IF DBMS_LOB.ISTEMPORARY(l_csv) = 1 THEN
        DBMS_LOB.FREETEMPORARY(l_csv);
    END IF;
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        IF DBMS_LOB.ISTEMPORARY(l_csv) = 1 THEN
            DBMS_LOB.FREETEMPORARY(l_csv);
        END IF;
        RAISE;
END;
/

SELECT CAST(extracted.file_name AS VARCHAR2(32)) AS extracted_file,
       DBMS_LOB.GETLENGTH(src.file_content) AS source_bytes,
       DBMS_LOB.GETLENGTH(extracted.file_content) AS extracted_bytes,
       CASE WHEN DBMS_LOB.COMPARE(src.file_content, extracted.file_content) = 0
            THEN 'IDENTICAL' ELSE 'DIFFERENT'
       END AS content_check
FROM zip_gzip_lab_files src
CROSS JOIN zip_gzip_lab_files extracted
WHERE src.file_name = 'customers_large.csv'
  AND extracted.file_name = 'customers_large_from_zip.csv';
