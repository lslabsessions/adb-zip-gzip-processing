-- Creates one ZIP containing both source CSVs

SET SERVEROUTPUT ON

DECLARE
    l_zip       BLOB;
    l_entries   APEX_ZIP.T_DIR_ENTRIES;
    l_name      VARCHAR2(32767);
BEGIN
    FOR f IN (
        SELECT file_name, file_content
        FROM zip_gzip_lab_files
        WHERE file_name IN ('customers_001.csv', 'customers_large.csv')
        ORDER BY file_name
    ) LOOP
        APEX_ZIP.ADD_FILE(
            p_zipped_blob => l_zip,
            p_file_name   => f.file_name,
            p_content     => f.file_content
        );
    END LOOP;

    APEX_ZIP.FINISH(p_zipped_blob => l_zip);

    -- Read the ZIP directory without extracting the files.
    l_entries := APEX_ZIP.GET_DIR_ENTRIES(p_zipped_blob => l_zip);
    IF l_entries.COUNT <> 2 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Expected both source CSV files.');
    END IF;

    INSERT INTO zip_gzip_lab_files (file_name, content_type, file_content)
    VALUES ('customers.zip', 'application/zip', l_zip);

    DBMS_OUTPUT.PUT_LINE('customers.zip (' || DBMS_LOB.GETLENGTH(l_zip) || ' bytes)');
    l_name := l_entries.FIRST;
    WHILE l_name IS NOT NULL LOOP
        DBMS_OUTPUT.PUT_LINE(l_name || ' | ' ||
            l_entries(l_name).uncompressed_length || ' bytes uncompressed');
        l_name := l_entries.NEXT(l_name);
    END LOOP;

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
