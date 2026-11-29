-- Generates a repetitive CSV with 100,000 rows and stores it as a BLOB to test compression on a bigger file

DECLARE
    c_row_count   CONSTANT PLS_INTEGER := 100000;
    c_chunk_limit CONSTANT PLS_INTEGER := 30000;

    l_text_buffer VARCHAR2(32767);
    l_row_text    VARCHAR2(200);
    l_raw_buffer  RAW(32767);
    l_file_blob   BLOB;
    l_buffer_bytes PLS_INTEGER := 0;

    PROCEDURE append_text_buffer IS
    BEGIN
        IF l_buffer_bytes > 0 THEN
            l_raw_buffer := UTL_RAW.CAST_TO_RAW(l_text_buffer);

            DBMS_LOB.WRITEAPPEND(
                lob_loc => l_file_blob,
                amount  => UTL_RAW.LENGTH(l_raw_buffer),
                buffer  => l_raw_buffer
            );

            l_text_buffer  := NULL;
            l_buffer_bytes := 0;
        END IF;
    END append_text_buffer;
BEGIN
    DBMS_LOB.CREATETEMPORARY(
        lob_loc => l_file_blob,
        cache   => TRUE
    );

    l_text_buffer :=
        'customer_id,customer_name,country,status' || CHR(10);
    l_buffer_bytes := LENGTHB(l_text_buffer);

    FOR i IN 1 .. c_row_count LOOP
        l_row_text :=
              TO_CHAR(i, 'FM000000')
            || ',Customer '
            || TO_CHAR(MOD(i - 1, 25) + 1, 'FM00')
            || ',Country '
            || TO_CHAR(MOD(i - 1, 10) + 1, 'FM00')
            || ','
            || CASE
                   WHEN MOD(i, 4) = 0 THEN 'ACTIVE'
                   ELSE 'INACTIVE'
               END
            || CHR(10);

        IF l_buffer_bytes + LENGTHB(l_row_text) > c_chunk_limit THEN
            append_text_buffer;
        END IF;

        l_text_buffer  := l_text_buffer || l_row_text;
        l_buffer_bytes := l_buffer_bytes + LENGTHB(l_row_text);
    END LOOP;

    append_text_buffer;

    INSERT INTO zip_gzip_lab_files (
        file_name,
        content_type,
        file_content
    )
    VALUES (
        'customers_large.csv',
        'text/csv',
        l_file_blob
    );

    COMMIT;

    DBMS_LOB.FREETEMPORARY(l_file_blob);
EXCEPTION
    WHEN OTHERS THEN
        IF l_file_blob IS NOT NULL
           AND DBMS_LOB.ISTEMPORARY(l_file_blob) = 1
        THEN
            DBMS_LOB.FREETEMPORARY(l_file_blob);
        END IF;
        RAISE;
END;
/

-- Check the generated file size
SELECT file_id,
       file_name,
       content_type,
       DBMS_LOB.GETLENGTH(file_content) AS size_bytes,
       created_at
FROM zip_gzip_lab_files
WHERE file_name = 'customers_large.csv';
