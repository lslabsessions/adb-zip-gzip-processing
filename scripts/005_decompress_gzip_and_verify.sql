-- Decompresses the large GZIP file (3,67MB) and stores the restored CSV as a BLOB
-- Compares the restored content with the original source file.

DECLARE
    l_compressed_blob   BLOB;
    l_decompressed_blob BLOB;
BEGIN
    SELECT file_content
      INTO l_compressed_blob
      FROM zip_gzip_lab_files
     WHERE file_name = 'customers_large.csv.gz';

    l_decompressed_blob := UTL_COMPRESS.LZ_UNCOMPRESS(
        src => l_compressed_blob
    );

    INSERT INTO zip_gzip_lab_files (
        file_name,
        content_type,
        file_content
    )
    VALUES (
        'customers_large_restored.csv',
        'text/csv',
        l_decompressed_blob
    );

    COMMIT;

    DBMS_LOB.FREETEMPORARY(l_decompressed_blob);
EXCEPTION
    WHEN OTHERS THEN
        IF l_decompressed_blob IS NOT NULL
           AND DBMS_LOB.ISTEMPORARY(l_decompressed_blob) = 1
        THEN
            DBMS_LOB.FREETEMPORARY(l_decompressed_blob);
        END IF;
        RAISE;
END;
/

-- Compare the original CSV with the decompressed BLOB.
SELECT src.file_name AS source_file,
       DBMS_LOB.GETLENGTH(src.file_content) AS source_bytes,
       restored.file_name AS restored_file,
       DBMS_LOB.GETLENGTH(restored.file_content) AS restored_bytes,
       DBMS_LOB.COMPARE(
           src.file_content,
           restored.file_content
       ) AS compare_result,
       CASE
           WHEN DBMS_LOB.COMPARE(
                    src.file_content,
                    restored.file_content
                ) = 0
           THEN 'IDENTICAL'
           ELSE 'DIFFERENT'
       END AS content_check
FROM zip_gzip_lab_files src
CROSS JOIN zip_gzip_lab_files restored
WHERE src.file_name = 'customers_large.csv'
  AND restored.file_name = 'customers_large_restored.csv';
