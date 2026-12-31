"! Lint stub, not part of the installation, see {@link IF_CDS_TEST_ENVIRONMENT}.
CLASS cl_cds_test_environment DEFINITION PUBLIC FINAL CREATE PRIVATE.

  PUBLIC SECTION.
    CLASS-METHODS create_for_multiple_cds
      IMPORTING i_for_entities TYPE if_cds_test_environment=>ty_entities
      RETURNING VALUE(result)  TYPE REF TO if_cds_test_environment.

ENDCLASS.


CLASS cl_cds_test_environment IMPLEMENTATION.

  METHOD create_for_multiple_cds.
    RETURN.
  ENDMETHOD.

ENDCLASS.
