USE DATABASE MAPPING_SP;

CREATE OR REPLACE TABLE PUBLIC.MAPPING_TABLE(
    SOURCE_TABLE    VARCHAR NOT NULL,
    SOURCE_COLUMN   VARCHAR NOT NULL,
    TARGET_TABLE    VARCHAR NOT NULL,
    TARGET_COLUMN   VARCHAR NOT NULL,
    PRIMARY_KEY     BOOLEAN NOT NULL
);






INSERT INTO PUBLIC.MAPPING_TABLE
(SOURCE_TABLE, SOURCE_COLUMN, TARGET_TABLE, TARGET_COLUMN, PRIMARY_KEY)
VALUES
('MUSTERI', 'MUSTERI_NO',      'CUSTOMER', 'CUSTOMER_ID',        TRUE),
('MUSTERI', 'MUSTERI_ISIM',    'CUSTOMER', 'CUSTOMER_NAME',      FALSE),
('MUSTERI', 'MUSTERI_SOYISIM', 'CUSTOMER', 'CUSTOMER_LAST_NAME', FALSE);


CREATE OR REPLACE PROCEDURE PUBLIC.SP_MERGE_TABLES(
    p_source_table VARCHAR,
    p_target_table VARCHAR
)
RETURNS STRING
LANGUAGE SQL
AS
DECLARE
    l_source_pk           VARCHAR;
    l_target_pk           VARCHAR;
    l_match_condition     VARCHAR;
    l_update_clause       VARCHAR;
    l_insert_target_cols  VARCHAR;
    l_insert_source_cols  VARCHAR;
    l_merge_stmt          VARCHAR;
BEGIN

    /* STEP 1: READ PRIMARY KEY */
    SELECT SOURCE_COLUMN, TARGET_COLUMN
      INTO :l_source_pk, :l_target_pk
    FROM PUBLIC.MAPPING_TABLE
    WHERE SOURCE_TABLE = :p_source_table
      AND TARGET_TABLE = :p_target_table
      AND PRIMARY_KEY  = TRUE;

    /* STEP 2: MATCH CONDITION */
    l_match_condition := 'T.' || l_target_pk || ' = S.' || l_source_pk;

    /* STEP 3: UPDATE SET CLAUSE (NON-PK) */
    SELECT LISTAGG(
               'T.' || TARGET_COLUMN || ' = S.' || SOURCE_COLUMN,
               ', '
           ) WITHIN GROUP (ORDER BY TARGET_COLUMN)
      INTO :l_update_clause
    FROM PUBLIC.MAPPING_TABLE
    WHERE SOURCE_TABLE = :p_source_table
      AND TARGET_TABLE = :p_target_table
      AND PRIMARY_KEY  = FALSE;

    /* STEP 4: INSERT TARGET COLUMNS */
    SELECT LISTAGG(TARGET_COLUMN, ', ')
      WITHIN GROUP (ORDER BY TARGET_COLUMN)
      INTO :l_insert_target_cols
    FROM PUBLIC.MAPPING_TABLE
    WHERE SOURCE_TABLE = :p_source_table
      AND TARGET_TABLE = :p_target_table;

    /* STEP 5: INSERT SOURCE COLUMNS */
    SELECT LISTAGG('S.' || SOURCE_COLUMN, ', ')
      WITHIN GROUP (ORDER BY TARGET_COLUMN)
      INTO :l_insert_source_cols
    FROM PUBLIC.MAPPING_TABLE
    WHERE SOURCE_TABLE = :p_source_table
      AND TARGET_TABLE = :p_target_table;

    /* STEP 6: BUILD MERGE STATEMENT */
    l_merge_stmt :=
          'MERGE INTO ' || p_target_table || ' T '
        || 'USING ' || p_source_table || ' S '
        || ' ON ' || l_match_condition || ' '
        || 'WHEN MATCHED THEN UPDATE SET ' || l_update_clause || ' '
        || 'WHEN NOT MATCHED THEN INSERT (' || l_insert_target_cols || ') '
        || 'VALUES (' || l_insert_source_cols || ')';

    RETURN l_merge_stmt;

END;






CALL SP_MERGE_TABLES('MUSTERI','CUSTOMER');




SELECT * FROM ERROR_MONITOR;
