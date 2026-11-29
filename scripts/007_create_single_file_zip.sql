-- Create a ZIP containing the original CSV

DECLARE
    l_csv BLOB;
    l_zip BLOB;
BEGIN
    SELECT file_content INTO l_csv
    FROM zip_gzip_lab_files
    WHERE file_name = 'customers_001.csv';

    APEX_ZIP.ADD_FILE(
        p_zipped_blob => l_zip,
        p_file_name   => 'customers_001.csv',
        p_content     => l_csv
    );
    APEX_ZIP.FINISH(p_zipped_blob => l_zip);

    INSERT INTO zip_gzip_lab_files (file_name, content_type, file_content)
    VALUES ('customers_001.zip', 'application/zip', l_zip);

    DBMS_LOB.FREETEMPORARY(l_zip);
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        IF DBMS_LOB.ISTEMPORARY(l_zip) = 1 THEN
            DBMS_LOB.FREETEMPORARY(l_zip);
        END IF;
        RAISE;
END;
/

SELECT file_name, content_type, DBMS_LOB.GETLENGTH(file_content) AS size_bytes
FROM zip_gzip_lab_files
WHERE file_name IN ('customers_001.csv', 'customers_001.zip')
ORDER BY file_name;
