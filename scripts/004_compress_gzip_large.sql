-- Compresses the large sample CSV into a GZIP-compatible BLOB
-- Uses quality level 6 and stores the compressed file in the lab table

DECLARE
    l_source_blob     BLOB;
    l_compressed_blob BLOB;
    l_quality         PLS_INTEGER := 6;
BEGIN
    SELECT file_content
      INTO l_source_blob
      FROM zip_gzip_lab_files
     WHERE file_name = 'customers_large.csv';

    l_compressed_blob := UTL_COMPRESS.LZ_COMPRESS(
        src     => l_source_blob,
        quality => l_quality
    );

    INSERT INTO zip_gzip_lab_files (
        file_name,
        content_type,
        file_content
    )
    VALUES (
        'customers_large.csv.gz',
        'application/gzip',
        l_compressed_blob
    );

    COMMIT;

    DBMS_LOB.FREETEMPORARY(l_compressed_blob);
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

-- Compare the source and compressed file sizes.
SELECT src.file_name AS source_file,
       DBMS_LOB.GETLENGTH(src.file_content) AS source_bytes,
       gz.file_name AS gzip_file,
       DBMS_LOB.GETLENGTH(gz.file_content) AS gzip_bytes,
       ROUND(
           (1 - DBMS_LOB.GETLENGTH(gz.file_content)
                / DBMS_LOB.GETLENGTH(src.file_content)) * 100,
           2
       ) AS size_reduction_pct
FROM zip_gzip_lab_files src
CROSS JOIN zip_gzip_lab_files gz
WHERE src.file_name = 'customers_large.csv'
  AND gz.file_name = 'customers_large.csv.gz';
