-- Extract each CSV from customers.zip and compare it with its source BLOB

SET SERVEROUTPUT ON

DECLARE
    l_zip       BLOB;
    l_entries   APEX_ZIP.T_DIR_ENTRIES;
    l_name      VARCHAR2(32767);
    l_extracted BLOB;
    l_source    BLOB;
    l_result    VARCHAR2(10);
BEGIN
    SELECT file_content INTO l_zip
    FROM zip_gzip_lab_files
    WHERE file_name = 'customers.zip';

    l_entries := APEX_ZIP.GET_DIR_ENTRIES(
        p_zipped_blob => l_zip,
        p_only_files  => TRUE
    );

    DBMS_OUTPUT.PUT_LINE('FILE_NAME | EXTRACTED_BYTES | CONTENT_CHECK');
    l_name := l_entries.FIRST;
    WHILE l_name IS NOT NULL LOOP
        l_extracted := APEX_ZIP.GET_FILE_CONTENT(
            p_zipped_blob => l_zip,
            p_dir_entry   => l_entries(l_name)
        );

        SELECT file_content INTO l_source
        FROM zip_gzip_lab_files
        WHERE file_name = l_name;

        l_result := CASE WHEN DBMS_LOB.COMPARE(l_source, l_extracted) = 0
                         THEN 'IDENTICAL' ELSE 'DIFFERENT' END;
        DBMS_OUTPUT.PUT_LINE(l_name || ' | ' || DBMS_LOB.GETLENGTH(l_extracted)
                             || ' | ' || l_result);

        IF DBMS_LOB.ISTEMPORARY(l_extracted) = 1 THEN
            DBMS_LOB.FREETEMPORARY(l_extracted);
        END IF;
        l_name := l_entries.NEXT(l_name);
    END LOOP;
EXCEPTION
    WHEN OTHERS THEN
        IF DBMS_LOB.ISTEMPORARY(l_extracted) = 1 THEN
            DBMS_LOB.FREETEMPORARY(l_extracted);
        END IF;
        RAISE;
END;
/
