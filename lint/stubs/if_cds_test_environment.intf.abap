"! Lint stub, not part of the installation: the API package abaplint reads does not
"! contain this released SAP interface. It holds only what the tests of this project use.
INTERFACE if_cds_test_environment PUBLIC.

  TYPES: BEGIN OF ty_entity,
           i_for_entity TYPE string,
         END OF ty_entity,
         ty_entities TYPE STANDARD TABLE OF ty_entity WITH EMPTY KEY.

  METHODS clear_doubles.

  METHODS destroy.

  METHODS enable_double_redirection.

  METHODS insert_test_data
    IMPORTING i_data TYPE ANY TABLE.

ENDINTERFACE.
