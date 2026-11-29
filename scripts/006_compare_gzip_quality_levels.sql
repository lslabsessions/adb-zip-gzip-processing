-- Compresses the same CSV using quality levels 1, 6, and 9
-- Stores each result and reports elapsed time in seconds and compressed sizes.

SET SERVEROUTPUT ON

DECLARE
    l_source_blob     BLOB;
    l_compressed_blob BLOB;
    l_start_ticks     PLS_INTEGER;
    l_elapsed_cs      PLS_INTEGER;
BEGIN
    SELECT file_content
      INTO l_source_blob
      FROM zip_gzip_lab_files
     WHERE file_name = 'customers_large.csv';

    FOR level_row IN (
        SELECT 1 AS quality FROM dual
        UNION ALL
        SELECT 6 AS quality FROM dual
        UNION ALL
        SELECT 9 AS quality FROM dual
        ORDER BY quality
    ) LOOP
        l_start_ticks := DBMS_UTILITY.GET_TIME;

        l_compressed_blob := UTL_COMPRESS.LZ_COMPRESS(
            src     => l_source_blob,
            quality => level_row.quality
        );

        l_elapsed_cs := DBMS_UTILITY.GET_TIME - l_start_ticks;

        INSERT INTO zip_gzip_lab_files (
            file_name,
            content_type,
            file_content
        )
        VALUES (
            'customers_large_q' || level_row.quality || '.csv.gz',
            'application/gzip',
            l_compressed_blob
        );

        DBMS_OUTPUT.PUT_LINE(
            'Quality ' || level_row.quality
            || ' elapsed time (seconds): '
            || ROUND(l_elapsed_cs / 100, 2)
        );

        DBMS_LOB.FREETEMPORARY(l_compressed_blob);
    END LOOP;

    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        IF l_compressed_blob IS NOT NULL
           AND DBMS_LOB.ISTEMPORARY(l_compressed_blob) = 1
        THEN
            DBMS_LOB.FREETEMPORARY(l_compressed_blob);
        END IF;
        RAISE;
END;
/

-- Compare compressed sizes and reduction percentages
SELECT test.file_name AS gzip_file,
       DBMS_LOB.GETLENGTH(src.file_content) AS source_bytes,
       DBMS_LOB.GETLENGTH(test.file_content) AS gzip_bytes,
       ROUND(
           (1 - DBMS_LOB.GETLENGTH(test.file_content)
                / DBMS_LOB.GETLENGTH(src.file_content)) * 100,
           2
       ) AS size_reduction_pct
FROM zip_gzip_lab_files src
CROSS JOIN zip_gzip_lab_files test
WHERE src.file_name = 'customers_large.csv'
  AND test.file_name IN (
      'customers_large_q1.csv.gz',
      'customers_large_q6.csv.gz',
      'customers_large_q9.csv.gz'
  )
ORDER BY test.file_name;
