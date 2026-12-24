*"* use this source file for your ABAP unit test classes

"! Fixed user and clock, so that the stamped administrative fields are predictable.
CLASS ltd_fixed_system_context DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.

    INTERFACES zif_da_system_context.

    CONSTANTS user       TYPE zif_da_system_context=>ty_user       VALUE 'TESTUSER'         ##NO_TEXT.
    CONSTANTS time_stamp TYPE zif_da_system_context=>ty_time_stamp VALUE '20260918120000.0000000'.
    CONSTANTS today      TYPE d VALUE '20260918'.
    CONSTANTS now        TYPE t VALUE '120000'.

ENDCLASS.


CLASS ltd_fixed_system_context IMPLEMENTATION.

  METHOD zif_da_system_context~user_name.
    result = user.
  ENDMETHOD.

  METHOD zif_da_system_context~time_stamp.
    result = time_stamp.
  ENDMETHOD.

  METHOD zif_da_system_context~current_date.
    result = today.
  ENDMETHOD.

  METHOD zif_da_system_context~current_time.
    result = now.
  ENDMETHOD.

ENDCLASS.


"! Repository in which another LUW is faster: the first inserts find their counter taken.
CLASS ltd_contested_repository DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.

    INTERFACES zif_da_repository PARTIALLY IMPLEMENTED.

    "! Rows that made it into the table.
    DATA stored   TYPE zif_da_variants=>ty_variants READ-ONLY.
    "! Inserts that were tried, successful or not.
    DATA attempts TYPE i READ-ONLY.

    "! @parameter lost_races | Inserts that find their counter taken before one succeeds
    METHODS constructor
      IMPORTING lost_races TYPE i.

  PRIVATE SECTION.

    DATA lost_races TYPE i.

ENDCLASS.


CLASS ltd_contested_repository IMPLEMENTATION.

  METHOD constructor.
    me->lost_races = lost_races.
  ENDMETHOD.

  METHOD zif_da_repository~read_last_counters.
    " every lost race left a row of the other LUW behind
    result = VALUE #( FOR key IN keys
                      ( progname    = key-progname
                        parameterid = key-parameterid
                        counter     = attempts ) ).
  ENDMETHOD.

  METHOD zif_da_repository~insert_row.
    attempts += 1.
    result = xsdbool( attempts > lost_races ).

    IF result = abap_true.
      INSERT row INTO TABLE stored.
    ENDIF.
  ENDMETHOD.

ENDCLASS.


"! Covers {@link ZCL_DA_VARIANTS} through its public interface.
"! <p>The configuration table is replaced by an Open SQL test double, so no test
"! touches real data and no test depends on what happens to exist in the system.</p>
CLASS ltc_variants DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.

    CLASS-DATA sql_environment TYPE REF TO if_osql_test_environment.
    DATA       cut             TYPE REF TO zif_da_variants.

    CONSTANTS test_program   TYPE zif_da_variants=>ty_progname     VALUE 'TEST_PROG'    ##NO_TEXT.
    CONSTANTS test_parameter TYPE zif_da_variants=>ty_parameterid  VALUE 'UNIT_TEST'    ##NO_TEXT.
    CONSTANTS global_program TYPE zif_da_variants=>ty_progname     VALUE 'GLOBAL'       ##NO_TEXT.
    CONSTANTS elementary_el  TYPE zif_da_variants=>ty_data_el      VALUE 'ZDE_DA_SIGN'  ##NO_TEXT.
    CONSTANTS structured_el  TYPE zif_da_variants=>ty_data_el      VALUE 'ZTDA_VARIANTS' ##NO_TEXT.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup RAISING cx_static_check.

    " ----- get_variant, range target --------------------------------------
    "! The stored value must arrive in LOW of the caller's range.
    METHODS given_bt_then_range_low       FOR TESTING RAISING cx_static_check.
    "! Regression: the character-like bulk move used to drop HIGH.
    METHODS given_bt_then_range_high      FOR TESTING RAISING cx_static_check.
    "! Regression: HIGH must survive a caller range narrower than the stored type.
    METHODS given_narrow_range_then_high  FOR TESTING RAISING cx_static_check.
    "! Sign and option must reach the caller unchanged.
    METHODS given_bt_then_sign_and_option FOR TESTING RAISING cx_static_check.
    "! An EQ variant must leave HIGH untouched.
    METHODS given_eq_then_high_empty      FOR TESTING RAISING cx_static_check.
    "! In a date range that is an initial date, not eight blanks.
    METHODS given_eq_date_then_no_high    FOR TESTING RAISING cx_static_check.
    "! Range lines follow the counter, not the insertion order.
    METHODS given_two_rows_then_ordered   FOR TESTING RAISING cx_static_check.

    " ----- get_variant, scalar and table targets --------------------------
    "! FIELD_VALUE carries the value of the first active variant.
    METHODS given_rows_then_field_value   FOR TESTING RAISING cx_static_check.
    "! MAPPING_FIELD_VALUE carries the mapping value of the first variant.
    METHODS given_rows_then_map_value     FOR TESTING RAISING cx_static_check.
    "! Every active row produces one line in the value table.
    METHODS given_two_rows_then_two_vals  FOR TESTING RAISING cx_static_check.

    " ----- get_variant, mapping table -------------------------------------
    "! Regression for MAPPING_DATA_EL never being read.
    METHODS given_map_el_then_typed       FOR TESTING RAISING cx_static_check.
    "! The value column takes the type of the configured DATA_ELEMENT.
    METHODS given_data_el_then_typed      FOR TESTING RAISING cx_static_check.
    "! Rows without a mapping value are not part of the mapping table.
    METHODS given_no_map_value_then_skip  FOR TESTING RAISING cx_static_check.
    "! Every line pairs a value with its own mapping value.
    METHODS given_pairs_then_both_filled  FOR TESTING RAISING cx_static_check.

    " ----- get_variant, normalisation and error paths ---------------------
    "! Parameter and program are matched case insensitively.
    METHODS given_lower_case_then_found   FOR TESTING RAISING cx_static_check.
    "! An omitted program name falls back to GLOBAL.
    METHODS given_no_program_then_global  FOR TESTING RAISING cx_static_check.
    "! Inactive rows must stay invisible.
    METHODS given_inactive_then_error     FOR TESTING.
    "! An unknown parameter must raise instead of returning empty.
    METHODS given_no_row_then_error       FOR TESTING.
    "! A failed read must not leave the answer of an earlier one in the caller variable.
    METHODS given_no_row_then_cleared     FOR TESTING.
    "! Mixed data elements inside one parameter must be rejected.
    METHODS given_mixed_types_then_error  FOR TESTING.
    "! A stored data element that no longer exists must be reported.
    METHODS given_stored_bad_el_then_err  FOR TESTING.

    " ----- set_variant, happy paths ---------------------------------------
    "! The first row of a parameter gets counter 00001.
    METHODS given_empty_then_counter_one  FOR TESTING RAISING cx_static_check.
    "! Numbering continues after the highest stored counter.
    METHODS given_stored_then_next_ctr    FOR TESTING RAISING cx_static_check.
    "! Writing an existing counter replaces the row instead of appending.
    METHODS given_counter_then_replace    FOR TESTING RAISING cx_static_check.
    "! Replacing a row keeps its original creator.
    METHODS given_replace_then_creator    FOR TESTING RAISING cx_static_check.
    "! Replacing a row moves the change stamps, which are the etags of the Fiori application.
    METHODS given_replace_then_new_etag   FOR TESTING RAISING cx_static_check.
    "! An omitted description is generated.
    METHODS given_no_descr_then_generated FOR TESTING RAISING cx_static_check.
    "! The generated description names the date, the time and the user of the context.
    METHODS given_no_descr_then_context   FOR TESTING RAISING cx_static_check.
    "! A new row is stamped with the user and the time of the injected context.
    METHODS given_new_then_stamped        FOR TESTING RAISING cx_static_check.
    "! A supplied description is stored unchanged.
    METHODS given_descr_then_kept         FOR TESTING RAISING cx_static_check.
    "! An omitted sign defaults to include.
    METHODS given_no_sign_then_include    FOR TESTING RAISING cx_static_check.
    "! An omitted option defaults to equal.
    METHODS given_no_option_then_eq       FOR TESTING RAISING cx_static_check.
    "! Program, parameter and data element are stored in upper case.
    METHODS given_lower_case_then_upper   FOR TESTING RAISING cx_static_check.
    "! A mapping value that fits its data element is stored together with it.
    METHODS given_map_el_then_stored      FOR TESTING RAISING cx_static_check.
    "! A row written as inactive is not returned by get_variant.
    METHODS given_inactive_then_not_read  FOR TESTING.

    " ----- set_variant, validation ----------------------------------------
    "! An unknown data element must be rejected.
    METHODS given_bad_element_then_error  FOR TESTING.
    "! A data element that is not elementary must be rejected.
    METHODS given_struct_element_then_err FOR TESTING.
    "! An unknown mapping data element must be rejected.
    METHODS given_bad_map_el_then_error   FOR TESTING.
    "! It must be rejected without a mapping value, too, not with the first one that needs it.
    METHODS given_lone_map_el_then_error  FOR TESTING.
    "! BT without an upper bound must be rejected.
    METHODS given_bt_no_high_then_error   FOR TESTING.
    "! NB without an upper bound must be rejected.
    METHODS given_nb_no_high_then_error   FOR TESTING.
    "! An operator nobody evaluates must not reach the table.
    METHODS given_bad_option_then_error   FOR TESTING.

    " ----- conversion and tolerance paths ---------------------------------
    "! A value that does not fit the configured numeric type must be reported.
    METHODS given_text_in_numeric_then_err FOR TESTING.
    "! A caller target that cannot hold the value must be reported.
    METHODS given_int_target_then_error    FOR TESTING.
    "! A stored structured type must be reported, not dumped.
    METHODS given_stored_struct_then_err   FOR TESTING.
    "! A caller table without OPTION and HIGH must still be filled.
    METHODS given_partial_line_then_filled FOR TESTING RAISING cx_static_check.

    " ----- constructor ----------------------------------------------------
    "! An unknown configuration table must be rejected.
    METHODS given_bad_table_then_error    FOR TESTING.
    "! A table outside the allowed packages must be rejected.
    METHODS given_foreign_pack_then_error FOR TESTING.
    "! An injected table without a package list must be rejected.
    METHODS given_no_packages_then_error  FOR TESTING.
    "! The shipped table needs no package list.
    METHODS given_default_table_then_ok   FOR TESTING RAISING cx_static_check.

    " ----- helpers --------------------------------------------------------
    METHODS insert_variant
      IMPORTING value           TYPE zif_da_variants=>ty_value       OPTIONAL
                high_value      TYPE zif_da_variants=>ty_value       OPTIONAL
                option          TYPE zde_da_opt                      DEFAULT 'EQ'
                sign            TYPE zde_da_sign                     DEFAULT 'I'
                counter         TYPE zif_da_variants=>ty_counter     DEFAULT '00001'
                data_element    TYPE zif_da_variants=>ty_data_el     OPTIONAL
                mapping_value   TYPE zif_da_variants=>ty_value       OPTIONAL
                mapping_data_el TYPE zif_da_variants=>ty_data_el     OPTIONAL
                program_name    TYPE zif_da_variants=>ty_progname    DEFAULT test_program
                parameter_id    TYPE zif_da_variants=>ty_parameterid DEFAULT test_parameter
                created_by      TYPE ztda_variants-created_by         OPTIONAL
                is_active       TYPE abap_boolean                    DEFAULT abap_true.

    METHODS read_row
      IMPORTING counter       TYPE zif_da_variants=>ty_counter DEFAULT '00001'
      RETURNING VALUE(result) TYPE ztda_variants.

    METHODS mapping_column_length
      IMPORTING mapping_values TYPE REF TO data
                column         TYPE string
      RETURNING VALUE(result)  TYPE i.

ENDCLASS.


CLASS ltc_variants IMPLEMENTATION.

  METHOD class_setup.
    " the draft table is doubled as well, get_last_counter( ) reads it
    sql_environment = cl_osql_test_environment=>create(
                          i_dependency_list = VALUE #( ( 'ZTDA_VARIANTS' )
                                                       ( 'ZTDA_VARIANTS_D' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    sql_environment->destroy( ).
  ENDMETHOD.

  METHOD setup.
    sql_environment->clear_doubles( ).
    cut = NEW zcl_da_variants( system_context = NEW ltd_fixed_system_context( ) ).
  ENDMETHOD.


  METHOD given_bt_then_range_low.

    " given
    insert_variant( value = '1000' high_value = '2000' option = 'BT' ).

    " when
    DATA range TYPE RANGE OF zif_da_variants=>ty_value.
    cut->get_variant( EXPORTING parameter_id = test_parameter
                                program_name = test_program
                      IMPORTING range        = range ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = '1000'
        act = range[ 1 ]-low
        msg = 'LOW of the range must carry the stored value' ).

  ENDMETHOD.


  METHOD given_bt_then_range_high.

    " given
    insert_variant( value = '1000' high_value = '2000' option = 'BT' ).

    " when
    DATA range TYPE RANGE OF zif_da_variants=>ty_value.
    cut->get_variant( EXPORTING parameter_id = test_parameter
                                program_name = test_program
                      IMPORTING range        = range ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = '2000'
        act = range[ 1 ]-high
        msg = 'HIGH of the range must carry the stored upper bound' ).

  ENDMETHOD.


  METHOD given_narrow_range_then_high.

    " given - a BT variant stored with the native 255 character column type
    insert_variant( value = '1000' high_value = '2000' option = 'BT' ).

    " when - the caller uses a narrow range type, exactly as the README shows
    TYPES ty_plant TYPE c LENGTH 4.
    DATA plant_range TYPE RANGE OF ty_plant.

    cut->get_variant( EXPORTING parameter_id = test_parameter
                                program_name = test_program
                      IMPORTING range        = plant_range ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = '2000'
        act = plant_range[ 1 ]-high
        msg = 'HIGH must survive a caller range type narrower than the stored type' ).

  ENDMETHOD.


  METHOD given_bt_then_sign_and_option.

    " given
    insert_variant( value = '1000' high_value = '2000' option = 'BT' sign = 'E' ).

    " when
    DATA range TYPE RANGE OF zif_da_variants=>ty_value.
    cut->get_variant( EXPORTING parameter_id = test_parameter
                                program_name = test_program
                      IMPORTING range        = range ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = 'EBT'
        act = |{ range[ 1 ]-sign }{ range[ 1 ]-option }|
        msg = 'SIGN and OPTION must reach the caller unchanged' ).

  ENDMETHOD.


  METHOD given_eq_then_high_empty.

    " given
    insert_variant( value = '1000' option = 'EQ' ).

    " when
    DATA range TYPE RANGE OF zif_da_variants=>ty_value.
    cut->get_variant( EXPORTING parameter_id = test_parameter
                                program_name = test_program
                      IMPORTING range        = range ).

    " then
    cl_abap_unit_assert=>assert_initial(
        act = range[ 1 ]-high
        msg = 'HIGH must stay empty for an EQ variant' ).

  ENDMETHOD.


  METHOD given_eq_date_then_no_high.

    " given
    insert_variant( value = '20260918' option = 'EQ' ).

    " when
    DATA date_range TYPE RANGE OF d.
    cut->get_variant( EXPORTING parameter_id = test_parameter
                                program_name = test_program
                      IMPORTING range        = date_range ).

    " then
    cl_abap_unit_assert=>assert_initial(
        act = date_range[ 1 ]-high
        msg = `An upper bound that is not configured must not become a date of blanks` ).

  ENDMETHOD.


  METHOD given_two_rows_then_ordered.

    " given - inserted in reverse order on purpose
    insert_variant( value = 'SECOND' counter = '00002' ).
    insert_variant( value = 'FIRST'  counter = '00001' ).

    " when
    DATA range TYPE RANGE OF zif_da_variants=>ty_value.
    cut->get_variant( EXPORTING parameter_id = test_parameter
                                program_name = test_program
                      IMPORTING range        = range ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = 'FIRST'
        act = range[ 1 ]-low
        msg = 'Range lines must be ordered by counter, not by insertion order' ).

  ENDMETHOD.


  METHOD given_rows_then_field_value.

    " given
    insert_variant( value = 'FIRST'  counter = '00001' ).
    insert_variant( value = 'SECOND' counter = '00002' ).

    " when
    DATA value TYPE zif_da_variants=>ty_value.
    cut->get_variant( EXPORTING parameter_id = test_parameter
                                program_name = test_program
                      IMPORTING field_value  = value ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = 'FIRST'
        act = value
        msg = 'FIELD_VALUE must carry the value of the first active variant' ).

  ENDMETHOD.


  METHOD given_rows_then_map_value.

    " given
    insert_variant( value = 'A' mapping_value = 'MAPPED_A' ).

    " when
    DATA mapping TYPE zif_da_variants=>ty_value.
    cut->get_variant( EXPORTING parameter_id        = test_parameter
                                program_name        = test_program
                      IMPORTING mapping_field_value = mapping ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = 'MAPPED_A'
        act = mapping
        msg = 'MAPPING_FIELD_VALUE must carry the mapping of the first variant' ).

  ENDMETHOD.


  METHOD given_two_rows_then_two_vals.

    " given
    insert_variant( value = '1000' counter = '00001' ).
    insert_variant( value = '2000' counter = '00002' ).

    " when
    DATA values TYPE STANDARD TABLE OF zif_da_variants=>ty_value WITH EMPTY KEY.
    cut->get_variant( EXPORTING parameter_id = test_parameter
                                program_name = test_program
                      IMPORTING values       = values ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = 2
        act = lines( values )
        msg = 'Every active row must produce exactly one value line' ).

  ENDMETHOD.


  METHOD given_map_el_then_typed.

    " given - a mapping value typed with a one character data element
    insert_variant( value           = 'A'
                    mapping_value   = 'I'
                    mapping_data_el = elementary_el ).

    " when
    DATA mapping_values TYPE REF TO data.
    cut->get_variant( EXPORTING parameter_id   = test_parameter
                                program_name   = test_program
                      IMPORTING mapping_values = mapping_values ).

    " then - the column must use the configured element, not the 255 char fallback
    DATA reference TYPE zde_da_sign.

    cl_abap_unit_assert=>assert_equals(
        exp = cl_abap_typedescr=>describe_by_data( reference )->length
        act = mapping_column_length( mapping_values = mapping_values
                                     column         = `MAPPING_VALUE` )
        msg = 'MAPPING_VALUE must use the configured mapping data element' ).

  ENDMETHOD.


  METHOD given_data_el_then_typed.

    " given
    insert_variant( value         = 'I'
                    data_element  = elementary_el
                    mapping_value = 'MAPPED' ).

    " when
    DATA mapping_values TYPE REF TO data.
    cut->get_variant( EXPORTING parameter_id   = test_parameter
                                program_name   = test_program
                      IMPORTING mapping_values = mapping_values ).

    " then
    DATA reference TYPE zde_da_sign.

    cl_abap_unit_assert=>assert_equals(
        exp = cl_abap_typedescr=>describe_by_data( reference )->length
        act = mapping_column_length( mapping_values = mapping_values
                                     column         = `VALUE` )
        msg = 'VALUE must use the configured data element' ).

  ENDMETHOD.


  METHOD given_no_map_value_then_skip.

    " given - only the second row carries a mapping value
    insert_variant( value = 'A' counter = '00001' ).
    insert_variant( value = 'B' counter = '00002' mapping_value = 'MAPPED_B' ).

    " when
    DATA mapping_values TYPE REF TO data.
    cut->get_variant( EXPORTING parameter_id   = test_parameter
                                program_name   = test_program
                      IMPORTING mapping_values = mapping_values ).

    " then
    FIELD-SYMBOLS <pairs> TYPE STANDARD TABLE.
    ASSIGN mapping_values->* TO <pairs>.

    cl_abap_unit_assert=>assert_equals(
        exp = 1
        act = lines( <pairs> )
        msg = 'Rows without a mapping value must not appear in the mapping table' ).

  ENDMETHOD.


  METHOD given_pairs_then_both_filled.

    " given
    insert_variant( value = 'CUST_STD' counter = '00001' mapping_value = 'OR' ).
    insert_variant( value = 'CUST_RET' counter = '00002' mapping_value = 'RE' ).

    " when
    DATA mapping_values TYPE REF TO data.
    cut->get_variant( EXPORTING parameter_id   = test_parameter
                                program_name   = test_program
                      IMPORTING mapping_values = mapping_values ).

    " then
    FIELD-SYMBOLS <pairs> TYPE STANDARD TABLE.
    ASSIGN mapping_values->* TO <pairs>.

    DATA pairs TYPE string.

    LOOP AT <pairs> ASSIGNING FIELD-SYMBOL(<pair>).
      ASSIGN COMPONENT `VALUE` OF STRUCTURE <pair> TO FIELD-SYMBOL(<value>).
      cl_abap_unit_assert=>assert_subrc( exp = 0
                                         msg = `The pair must have a column VALUE` ).

      ASSIGN COMPONENT `MAPPING_VALUE` OF STRUCTURE <pair> TO FIELD-SYMBOL(<mapping_value>).
      cl_abap_unit_assert=>assert_subrc( exp = 0
                                         msg = `The pair must have a column MAPPING_VALUE` ).

      pairs = |{ pairs }{ <value> }={ <mapping_value> };|.
    ENDLOOP.

    cl_abap_unit_assert=>assert_equals(
        exp = `CUST_STD=OR;CUST_RET=RE;`
        act = pairs
        msg = `Every line must pair a value with its own mapping value` ).

  ENDMETHOD.


  METHOD given_lower_case_then_found.

    " given
    insert_variant( value = '1000' ).

    " when - the caller uses lower case
    DATA value TYPE zif_da_variants=>ty_value.
    cut->get_variant( EXPORTING parameter_id = CONV #( to_lower( test_parameter ) )
                                program_name = CONV #( to_lower( test_program ) )
                      IMPORTING field_value  = value ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = '1000'
        act = value
        msg = 'Parameter and program must be matched case insensitively' ).

  ENDMETHOD.


  METHOD given_no_program_then_global.

    " given - a variant stored for the default program
    insert_variant( value = '1000' program_name = global_program ).

    " when - the caller omits the program name
    DATA value TYPE zif_da_variants=>ty_value.
    cut->get_variant( EXPORTING parameter_id = test_parameter
                      IMPORTING field_value  = value ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = '1000'
        act = value
        msg = 'An omitted program name must fall back to GLOBAL' ).

  ENDMETHOD.


  METHOD given_inactive_then_error.

    " given
    insert_variant( value = '1000' is_active = abap_false ).

    " when
    TRY.
        DATA value TYPE zif_da_variants=>ty_value.
        cut->get_variant( EXPORTING parameter_id = test_parameter
                                    program_name = test_program
                          IMPORTING field_value  = value ).

        cl_abap_unit_assert=>fail( msg = 'An inactive variant must not be returned' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD given_no_row_then_error.

    TRY.
        DATA value TYPE zif_da_variants=>ty_value.
        cut->get_variant( EXPORTING parameter_id = 'DOES_NOT_EXIST'
                          IMPORTING field_value  = value ).

        cl_abap_unit_assert=>fail( msg = 'An unknown parameter must raise ZCX_DA_VARIANTS' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD given_no_row_then_cleared.

    " given - the variable still holds the answer of an earlier call
    DATA(value) = CONV zif_da_variants=>ty_value( 'EARLIER' ).

    " when
    TRY.
        cut->get_variant( EXPORTING parameter_id = 'DOES_NOT_EXIST'
                          IMPORTING field_value  = value ).

        cl_abap_unit_assert=>fail( msg = `An unknown parameter must raise ZCX_DA_VARIANTS` ).

      CATCH zcx_da_variants.
        " then
        cl_abap_unit_assert=>assert_initial(
            act = value
            msg = `A failed read must not pass for the answer of an earlier one` ).
    ENDTRY.

  ENDMETHOD.


  METHOD given_mixed_types_then_error.

    " given - two rows of one parameter describing two different types
    insert_variant( value = 'A' counter = '00001' data_element = 'ZDE_DA_SIGN' ).
    insert_variant( value = 'B' counter = '00002' data_element = 'ZDE_DA_OPT' ).

    " when
    TRY.
        DATA range TYPE RANGE OF zif_da_variants=>ty_value.
        cut->get_variant( EXPORTING parameter_id = test_parameter
                                    program_name = test_program
                          IMPORTING range        = range ).

        cl_abap_unit_assert=>fail( msg = 'Mixed data elements in one parameter must be rejected' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD given_stored_bad_el_then_err.

    " given - a data element that was valid when written but is gone now
    insert_variant( value         = 'A'
                    data_element  = 'ZDE_DOES_NOT_EXIST'
                    mapping_value = 'MAPPED' ).

    " when
    TRY.
        DATA mapping_values TYPE REF TO data.
        cut->get_variant( EXPORTING parameter_id   = test_parameter
                                    program_name   = test_program
                          IMPORTING mapping_values = mapping_values ).

        cl_abap_unit_assert=>fail( msg = 'An unresolvable stored data element must be reported' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD given_empty_then_counter_one.

    " when
    cut->set_variant( parameter_id = test_parameter
                      program_name = test_program
                      field_value  = '1000' ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = '00001'
        act = read_row( )-counter
        msg = 'The first row of a parameter must get counter 00001' ).

  ENDMETHOD.


  METHOD given_stored_then_next_ctr.

    " given
    insert_variant( value = 'A' counter = '00007' ).

    " when
    cut->set_variant( parameter_id = test_parameter
                      program_name = test_program
                      field_value  = 'B' ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = 'B'
        act = read_row( '00008' )-value
        msg = 'Numbering must continue after the highest stored counter' ).

  ENDMETHOD.


  METHOD given_counter_then_replace.

    " given
    cut->set_variant( parameter_id = test_parameter
                      program_name = test_program
                      counter      = '00001'
                      field_value  = '1000' ).

    " when - the same counter is written again
    cut->set_variant( parameter_id = test_parameter
                      program_name = test_program
                      counter      = '00001'
                      field_value  = '2000' ).

    " then
    DATA values TYPE STANDARD TABLE OF zif_da_variants=>ty_value WITH EMPTY KEY.
    cut->get_variant( EXPORTING parameter_id = test_parameter
                                program_name = test_program
                      IMPORTING values       = values ).

    cl_abap_unit_assert=>assert_equals(
        exp = 1
        act = lines( values )
        msg = 'Writing an existing counter must replace the row, not append one' ).

  ENDMETHOD.


  METHOD given_replace_then_creator.

    " given - a row created by somebody else
    insert_variant( value = 'A' created_by = 'ORIGINAL' ).

    " when
    cut->set_variant( parameter_id = test_parameter
                      program_name = test_program
                      counter      = '00001'
                      field_value  = 'B' ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = 'ORIGINAL'
        act = read_row( )-created_by
        msg = 'Replacing a row must not rewrite its original creator' ).

  ENDMETHOD.


  METHOD given_replace_then_new_etag.

    " given
    insert_variant( value = 'A' ).

    " when
    cut->set_variant( parameter_id = test_parameter
                      program_name = test_program
                      counter      = '00001'
                      field_value  = 'B' ).

    " then
    DATA(row) = read_row( ).

    cl_abap_unit_assert=>assert_equals(
        exp = ltd_fixed_system_context=>time_stamp
        act = row-local_last_changed_at
        msg = `The etag must move, or the application would overwrite the change` ).

    cl_abap_unit_assert=>assert_equals(
        exp = ltd_fixed_system_context=>time_stamp
        act = row-last_changed_at
        msg = `The total etag must move, or an open draft would overwrite the change` ).

    cl_abap_unit_assert=>assert_equals(
        exp = ltd_fixed_system_context=>user
        act = row-last_changed_by
        msg = `A replaced row must name who changed it` ).

  ENDMETHOD.


  METHOD given_no_descr_then_generated.

    " when
    cut->set_variant( parameter_id = test_parameter
                      program_name = test_program
                      field_value  = '1000' ).

    " then
    cl_abap_unit_assert=>assert_not_initial(
        act = read_row( )-description
        msg = 'An omitted description must be generated' ).

  ENDMETHOD.

  METHOD given_no_descr_then_context.

    " when
    cut->set_variant( parameter_id = test_parameter
                      program_name = test_program
                      field_value  = '1000' ).

    " then - the fixed context must be visible in the text, in ISO format
    DATA(description) = CONV string( read_row( )-description ).
    DATA(user_name)   = CONV string( ltd_fixed_system_context=>user ).

    cl_abap_unit_assert=>assert_true(
        act = xsdbool( description CS `2026-09-18` AND description CS `12:00:00` AND description CS user_name )
        msg = `The generated description must carry the date, time and user of the context` ).

  ENDMETHOD.


  METHOD given_new_then_stamped.

    " when
    cut->set_variant( parameter_id = test_parameter
                      program_name = test_program
                      field_value  = '1000' ).

    " then
    DATA(row) = read_row( ).

    cl_abap_unit_assert=>assert_equals(
        exp = ltd_fixed_system_context=>user
        act = row-created_by
        msg = `A new row must be created by the user of the injected context` ).

    cl_abap_unit_assert=>assert_equals(
        exp = ltd_fixed_system_context=>time_stamp
        act = row-created_at
        msg = `A new row must carry the time stamp of the injected context` ).

  ENDMETHOD.


  METHOD given_descr_then_kept.

    " when
    cut->set_variant( parameter_id = test_parameter
                      program_name = test_program
                      field_value  = '1000'
                      description  = 'Plant for operations' ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = 'Plant for operations'
        act = read_row( )-description
        msg = 'A supplied description must be stored unchanged' ).

  ENDMETHOD.


  METHOD given_no_sign_then_include.

    " when
    cut->set_variant( parameter_id = test_parameter
                      program_name = test_program
                      field_value  = '1000' ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = 'I'
        act = read_row( )-sign
        msg = 'An omitted sign must default to include' ).

  ENDMETHOD.


  METHOD given_no_option_then_eq.

    " when
    cut->set_variant( parameter_id = test_parameter
                      program_name = test_program
                      field_value  = '1000' ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = 'EQ'
        act = read_row( )-opt
        msg = 'An omitted option must default to equal' ).

  ENDMETHOD.


  METHOD given_lower_case_then_upper.

    " when - the value has to fit ZDE_DA_SIGN, which is one character wide
    cut->set_variant( parameter_id = CONV #( to_lower( test_parameter ) )
                      program_name = CONV #( to_lower( test_program ) )
                      field_value  = 'I'
                      data_element = CONV #( to_lower( elementary_el ) ) ).

    " then
    DATA(row) = read_row( ).

    cl_abap_unit_assert=>assert_equals(
        exp = |{ test_program }{ test_parameter }{ elementary_el }|
        act = |{ row-progname }{ row-parameterid }{ row-data_element }|
        msg = 'Program, parameter and data element must be stored in upper case' ).

  ENDMETHOD.


  METHOD given_map_el_then_stored.

    " when
    cut->set_variant( parameter_id         = test_parameter
                      program_name         = test_program
                      field_value          = 'CUST_STD'
                      mapping_field_value  = 'E'
                      mapping_data_element = 'ZDE_DA_SIGN' ).

    " then
    DATA(row) = read_row( ).

    cl_abap_unit_assert=>assert_equals(
        exp = 'E'
        act = row-mapping_value
        msg = `A mapping value that fits its data element must be stored` ).

    cl_abap_unit_assert=>assert_equals(
        exp = 'ZDE_DA_SIGN'
        act = row-mapping_data_el
        msg = `The data element of the mapping value must be stored with it` ).

  ENDMETHOD.


  METHOD given_inactive_then_not_read.

    " given
    TRY.
        cut->set_variant( parameter_id = test_parameter
                          program_name = test_program
                          field_value  = '1000'
                          is_active    = abap_false ).

      CATCH zcx_da_variants INTO DATA(write_error).
        cl_abap_unit_assert=>fail( msg = write_error->get_text( ) ).
    ENDTRY.

    " when
    TRY.
        DATA value TYPE zif_da_variants=>ty_value.
        cut->get_variant( EXPORTING parameter_id = test_parameter
                                    program_name = test_program
                          IMPORTING field_value  = value ).

        cl_abap_unit_assert=>fail( msg = 'A row written as inactive must not be returned' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD given_bad_element_then_error.

    TRY.
        cut->set_variant( parameter_id = test_parameter
                          program_name = test_program
                          field_value  = '123'
                          data_element = 'ZDE_DOES_NOT_EXIST' ).

        cl_abap_unit_assert=>fail( msg = 'An unknown data element must be rejected' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD given_struct_element_then_err.

    TRY.
        cut->set_variant( parameter_id = test_parameter
                          program_name = test_program
                          field_value  = '123'
                          data_element = structured_el ).

        cl_abap_unit_assert=>fail( msg = 'A structured type must not be accepted as data element' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD given_bad_map_el_then_error.

    TRY.
        cut->set_variant( parameter_id         = test_parameter
                          program_name         = test_program
                          field_value          = '123'
                          mapping_field_value  = 'X'
                          mapping_data_element = 'ZDE_DOES_NOT_EXIST' ).

        cl_abap_unit_assert=>fail( msg = 'An unknown mapping data element must be rejected' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD given_lone_map_el_then_error.

    TRY.
        cut->set_variant( parameter_id         = test_parameter
                          program_name         = test_program
                          field_value          = '123'
                          mapping_data_element = 'ZDE_DOES_NOT_EXIST' ).

        cl_abap_unit_assert=>fail( msg = `An unknown mapping data element must be rejected` ).

      CATCH zcx_da_variants INTO DATA(error).
        cl_abap_unit_assert=>assert_equals(
            exp = zcx_da_variants=>invalid_mapping_element-msgno
            act = error->if_t100_message~t100key-msgno
            msg = `The mapping element must be named as the cause` ).
    ENDTRY.

  ENDMETHOD.


  METHOD given_bt_no_high_then_error.

    TRY.
        cut->set_variant( parameter_id = test_parameter
                          program_name = test_program
                          field_value  = '1000'
                          option       = zcl_da_variants=>opt_bt ).

        cl_abap_unit_assert=>fail( msg = 'BT without an upper bound must be rejected' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD given_nb_no_high_then_error.

    TRY.
        cut->set_variant( parameter_id = test_parameter
                          program_name = test_program
                          field_value  = '1000'
                          option       = zcl_da_variants=>opt_nb ).

        cl_abap_unit_assert=>fail( msg = 'NB without an upper bound must be rejected' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD given_bad_option_then_error.

    TRY.
        cut->set_variant( parameter_id = test_parameter
                          program_name = test_program
                          field_value  = '1000'
                          option       = 'XX' ).

        cl_abap_unit_assert=>fail( msg = 'An unknown operator must be rejected on write' ).

      CATCH zcx_da_variants INTO DATA(error).
        cl_abap_unit_assert=>assert_equals(
            exp = zcx_da_variants=>unknown_option-msgno
            act = error->if_t100_message~t100key-msgno
            msg = `The operator must be named as the cause` ).
    ENDTRY.

  ENDMETHOD.


  METHOD given_text_in_numeric_then_err.

    CONSTANTS numeric_el     TYPE zif_da_variants=>ty_data_el      VALUE 'INT4'.

    " given - a text value configured with a numeric data element
    insert_variant( value         = 'ABC'
                    data_element  = numeric_el
                    mapping_value = 'MAPPED' ).

    " when
    TRY.
        DATA mapping_values TYPE REF TO data.
        cut->get_variant( EXPORTING parameter_id   = test_parameter
                                    program_name   = test_program
                          IMPORTING mapping_values = mapping_values ).

        cl_abap_unit_assert=>fail( msg = 'A value that does not fit its type must be reported' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD given_int_target_then_error.

    " given
    insert_variant( value = 'ABC' ).

    " when - the caller asks for an integer
    TRY.
        DATA number TYPE i.
        cut->get_variant( EXPORTING parameter_id = test_parameter
                                    program_name = test_program
                          IMPORTING field_value  = number ).

        cl_abap_unit_assert=>fail( msg = 'A target that cannot hold the value must be reported' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD given_stored_struct_then_err.

    " given - a structured type reached the table, bypassing set_variant
    insert_variant( value         = 'A'
                    data_element  = structured_el
                    mapping_value = 'MAPPED' ).

    " when
    TRY.
        DATA mapping_values TYPE REF TO data.
        cut->get_variant( EXPORTING parameter_id   = test_parameter
                                    program_name   = test_program
                          IMPORTING mapping_values = mapping_values ).

        cl_abap_unit_assert=>fail( msg = 'A structured stored type must be reported, not dumped' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD given_partial_line_then_filled.

    " given
    insert_variant( value = '1000' high_value = '2000' option = 'BT' ).

    " when - the caller's line type only knows SIGN and LOW
    TYPES: BEGIN OF ty_partial,
             sign TYPE c LENGTH 1,
             low  TYPE c LENGTH 10,
           END OF ty_partial.
    DATA partial TYPE STANDARD TABLE OF ty_partial WITH EMPTY KEY.

    cut->get_variant( EXPORTING parameter_id = test_parameter
                                program_name = test_program
                      IMPORTING range        = partial ).

    " then - the known components are filled, the missing ones are skipped
    cl_abap_unit_assert=>assert_equals(
        exp = 'I1000'
        act = |{ partial[ 1 ]-sign }{ partial[ 1 ]-low }|
        msg = 'Components that the caller does not have must be skipped silently' ).

  ENDMETHOD.


  METHOD given_bad_table_then_error.

    TRY.
        DATA(unknown_table) = NEW zcl_da_variants( table_name = 'ZDA_NOT_A_TABLE'
                                                   packages   = 'ZDA_DYNAMIC_ASSIGNMENT' ) ##NEEDED.

        cl_abap_unit_assert=>fail( msg = 'An unknown configuration table must be rejected' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD given_foreign_pack_then_error.

    TRY.
        DATA(foreign) = NEW zcl_da_variants( table_name = 'ZTDA_VARIANTS_D'
                                             packages   = 'ZDA_NOT_MY_PACKAGE' ) ##NEEDED.

        cl_abap_unit_assert=>fail( msg = 'A table outside the allowed packages must be rejected' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD given_no_packages_then_error.

    TRY.
        DATA(unlisted) = NEW zcl_da_variants( table_name = 'ZTDA_VARIANTS_D' ) ##NEEDED.

        cl_abap_unit_assert=>fail( msg = 'An injected table must come with the packages it may live in' ).

      CATCH zcx_da_variants INTO DATA(error).
        cl_abap_unit_assert=>assert_equals(
            exp = zcx_da_variants=>packages_missing-msgno
            act = error->if_t100_message~t100key-msgno
            msg = `The missing package list must be named as the cause` ).
    ENDTRY.

  ENDMETHOD.


  METHOD given_default_table_then_ok.

    " given
    insert_variant( value = '1000' ).

    " when - the table the framework ships with, spelled in lower case, without packages
    cut = NEW zcl_da_variants( table_name = 'ztda_variants' ).

    DATA value TYPE zif_da_variants=>ty_value.
    cut->get_variant( EXPORTING parameter_id = test_parameter
                                program_name = test_program
                      IMPORTING field_value  = value ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = '1000'
        act = value
        msg = `The shipped table must work without any package list` ).

  ENDMETHOD.


  METHOD insert_variant.

    sql_environment->insert_test_data( VALUE zcl_da_variants=>ty_variants(
      ( progname        = program_name
        parameterid     = parameter_id
        counter         = counter
        is_active       = is_active
        sign            = sign
        opt             = option
        value           = value
        high_value      = high_value
        data_element    = data_element
        mapping_value   = mapping_value
        mapping_data_el = mapping_data_el
        created_by      = created_by ) ) ).

  ENDMETHOD.


  METHOD read_row.

    SELECT SINGLE FROM ztda_variants
      FIELDS progname, parameterid, counter, is_active, sign, opt,
             value, high_value, data_element, mapping_value, mapping_data_el,
             description, created_by, created_at,
             last_changed_by, last_changed_at, local_last_changed_at
      WHERE progname    = @test_program
        AND parameterid = @test_parameter
        AND counter     = @counter
      INTO CORRESPONDING FIELDS OF @result.

  ENDMETHOD.


  METHOD mapping_column_length.

    FIELD-SYMBOLS <pairs> TYPE STANDARD TABLE.
    ASSIGN mapping_values->* TO <pairs>.

    DATA(table_type) = CAST cl_abap_tabledescr( cl_abap_typedescr=>describe_by_data( <pairs> ) ).
    DATA(line_type)  = CAST cl_abap_structdescr( table_type->get_table_line_type( ) ).

    result = line_type->get_component_type( CONV #( column ) )->length.

  ENDMETHOD.

ENDCLASS.


"! Covers {@link ZCX_DA_VARIANTS}, which carries the free message text.
CLASS ltc_exception DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    "! The message variable must reach the text of the T100 message.
    METHODS given_textid_then_text_filled FOR TESTING.
    "! Without a text id the generic fallback must still answer.
    METHODS given_no_textid_then_no_dump  FOR TESTING.
    "! The exception chain must survive.
    METHODS given_previous_then_chained   FOR TESTING.
    "! The RAP framework must see an error unless told otherwise.
    METHODS given_default_then_error_sev  FOR TESTING.
    "! A message variable longer than 50 characters is cut, never dumped on.
    METHODS given_long_msgv_then_cut      FOR TESTING.

ENDCLASS.


CLASS ltc_exception IMPLEMENTATION.

  METHOD given_textid_then_text_filled.

    " given
    DATA(error) = NEW zcx_da_variants( textid = zcx_da_variants=>no_active_variant
                                       msgv1  = 'MY_PARAMETER' ).

    " then
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( error->get_text( ) CS `MY_PARAMETER` )
        msg = `get_text( ) must return the T100 text with the variable filled in` ).

  ENDMETHOD.


  METHOD given_no_textid_then_no_dump.

    " given
    DATA(error) = NEW zcx_da_variants( ).

    " when - the generic fallback must answer without a short dump
    DATA(fallback) = error->get_text( ).

    " then
    cl_abap_unit_assert=>assert_not_initial(
        act = fallback
        msg = `An exception without a text id must still describe itself` ).

  ENDMETHOD.


  METHOD given_previous_then_chained.

    " given
    DATA(cause) = NEW zcx_da_variants( textid = zcx_da_variants=>database_error ).
    DATA(error) = NEW zcx_da_variants( textid   = zcx_da_variants=>write_error
                                       previous = cause ).

    " then
    cl_abap_unit_assert=>assert_bound(
        act = error->previous
        msg = `The exception chain must be preserved` ).

  ENDMETHOD.


  METHOD given_default_then_error_sev.

    " given
    DATA(error) = NEW zcx_da_variants( textid = zcx_da_variants=>parameter_missing ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = if_abap_behv_message=>severity-error
        act = error->if_abap_behv_message~m_severity
        msg = `A framework message is an error unless a severity is passed` ).

  ENDMETHOD.


  METHOD given_long_msgv_then_cut.

    " given - a cause text far longer than a message variable
    DATA(error) = NEW zcx_da_variants( textid = zcx_da_variants=>database_error
                                       msgv1  = repeat( val = `x` occ = 200 ) ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = 50
        act = strlen( error->if_t100_dyn_msg~msgv1 )
        msg = `A message variable holds 50 characters, the rest is cut` ).

  ENDMETHOD.

ENDCLASS.


CLASS ltc_defects DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.

    TYPES ty_drafts TYPE STANDARD TABLE OF ztda_variants_d WITH EMPTY KEY.

    CLASS-DATA sql_environment TYPE REF TO if_osql_test_environment.
    DATA       cut             TYPE REF TO zif_da_variants.

    CONSTANTS test_program   TYPE zif_da_variants=>ty_progname    VALUE 'TEST_PROG'    ##NO_TEXT.
    CONSTANTS test_parameter TYPE zif_da_variants=>ty_parameterid VALUE 'UNIT_TEST'    ##NO_TEXT.
    CONSTANTS highest_ctr    TYPE zif_da_variants=>ty_counter     VALUE '99999'        ##NO_TEXT.
    CONSTANTS sign_el        TYPE zif_da_variants=>ty_data_el     VALUE 'ZDE_DA_SIGN'  ##NO_TEXT.
    CONSTANTS descr_el       TYPE zif_da_variants=>ty_data_el     VALUE 'ZDE_DA_DESCR' ##NO_TEXT.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup RAISING cx_static_check.

    " ----- defect 1, the append path must never overwrite -------------------
    "! An append that cannot be numbered must be rejected, not wrapped around.
    METHODS given_counter_full_then_error  FOR TESTING.
    "! Two appends must never end up on one key, whatever the numbering does.
    METHODS given_two_appends_then_no_loss FOR TESTING.
    "! Guard: a counter parked in the draft table must not be handed out twice.
    METHODS given_draft_counter_then_next  FOR TESTING RAISING cx_static_check.
    "! A counter another LUW took in the meantime is replaced by the next one.
    METHODS given_lost_race_then_next_ctr  FOR TESTING RAISING cx_static_check.
    "! An append that loses every race gives up after five attempts and says so.
    METHODS given_all_lost_then_message    FOR TESTING.

    " ----- defect 2, conversion errors on read must be reported --------------
    "! A value that does not fit a numeric caller range must raise, not dump.
    METHODS given_int_range_then_error     FOR TESTING.
    "! A value that does not fit a numeric caller table must raise, not dump.
    METHODS given_int_values_then_error    FOR TESTING.
    "! An upper bound that does not fit the caller range must raise, not dump.
    METHODS given_bad_high_then_error      FOR TESTING.
    "! A rejected read must not leave the lines before the bad one in the caller range.
    METHODS given_half_range_then_empty    FOR TESTING.
    "! A rejected read must not leave the lines before the bad one in the caller table.
    METHODS given_half_values_then_empty   FOR TESTING.

    " ----- defect 3, the mapping type is resolved from the wrong row ---------
    "! Mixed mapping data elements inside one parameter must be rejected.
    METHODS given_mixed_map_els_then_error FOR TESTING.
    "! The mapping column must be typed from the first row that maps anything.
    METHODS given_late_map_el_then_typed   FOR TESTING RAISING cx_static_check.

    " ----- defect 4, the API accepts what the Fiori application rejects --------
    "! An upper bound without a range option must be rejected on write.
    METHODS given_eq_with_high_then_error  FOR TESTING.
    "! A blank parameter id must be rejected on write.
    METHODS given_no_parameter_then_error  FOR TESTING.
    "! A blank value must be rejected on write.
    METHODS given_no_value_then_error      FOR TESTING.

    " ----- defect 5, messages must name their cause ---------------------------
    "! The exhausted counter must be reported with its own message.
    METHODS given_no_counter_then_message  FOR TESTING.
    "! Mixed mapping data elements must be reported with their own message.
    METHODS given_mixed_map_then_message   FOR TESTING.

    " ----- helpers ----------------------------------------------------------
    METHODS insert_variant
      IMPORTING value           TYPE zif_da_variants=>ty_value   OPTIONAL
                high_value      TYPE zif_da_variants=>ty_value   OPTIONAL
                option          TYPE zde_da_opt                  DEFAULT 'EQ'
                sign            TYPE zde_da_sign                 DEFAULT 'I'
                counter         TYPE zif_da_variants=>ty_counter DEFAULT '00001'
                data_element    TYPE zif_da_variants=>ty_data_el OPTIONAL
                mapping_value   TYPE zif_da_variants=>ty_value   OPTIONAL
                mapping_data_el TYPE zif_da_variants=>ty_data_el OPTIONAL.

    METHODS insert_draft
      IMPORTING counter TYPE zif_da_variants=>ty_counter.

    METHODS read_row
      IMPORTING counter       TYPE zif_da_variants=>ty_counter
      RETURNING VALUE(result) TYPE ztda_variants.

    METHODS count_rows
      RETURNING VALUE(result) TYPE i.

    METHODS mapping_column_length
      IMPORTING mapping_values TYPE REF TO data
                column         TYPE string
      RETURNING VALUE(result)  TYPE i.

ENDCLASS.


CLASS ltc_defects IMPLEMENTATION.

  METHOD class_setup.
    sql_environment = cl_osql_test_environment=>create(
                          i_dependency_list = VALUE #( ( 'ZTDA_VARIANTS' )
                                                       ( 'ZTDA_VARIANTS_D' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    sql_environment->destroy( ).
  ENDMETHOD.

  METHOD setup.
    sql_environment->clear_doubles( ).
    cut = NEW zcl_da_variants( system_context = NEW ltd_fixed_system_context( ) ).
  ENDMETHOD.


  METHOD given_counter_full_then_error.

    " given - the last counter of the parameter is already allocated
    insert_variant( value = 'STORED' counter = highest_ctr ).

    " when - the caller appends without a counter, so one has to be computed
    TRY.
        cut->set_variant( parameter_id = test_parameter
                          program_name = test_program
                          field_value  = 'NEW' ).

        cl_abap_unit_assert=>fail(
            msg = 'An append that cannot be numbered must be rejected' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD given_two_appends_then_no_loss.

    " given - the last counter of the parameter is already allocated
    insert_variant( value = 'STORED' counter = highest_ctr ).

    " when - two appends in a row, which today both compute the same counter
    TRY.
        cut->set_variant( parameter_id = test_parameter
                          program_name = test_program
                          field_value  = 'FIRST' ).

        cut->set_variant( parameter_id = test_parameter
                          program_name = test_program
                          field_value  = 'SECOND' ).

      CATCH zcx_da_variants.
        " a rejected append is correct behaviour, nothing was lost
        RETURN.
    ENDTRY.

    " then - two accepted appends must have produced two additional rows
    cl_abap_unit_assert=>assert_equals(
        exp = 3
        act = count_rows( )
        msg = 'An accepted append must never overwrite a row that is already stored' ).

  ENDMETHOD.


  METHOD given_draft_counter_then_next.

    " given - the Fiori application parks a pending counter in the draft table
    insert_draft( '00007' ).

    " when
    cut->set_variant( parameter_id = test_parameter
                      program_name = test_program
                      field_value  = 'A' ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = 'A'
        act = read_row( '00008' )-value
        msg = 'A counter parked in the draft table must not be handed out twice' ).

  ENDMETHOD.


  METHOD given_lost_race_then_next_ctr.

    " given - another LUW inserts counter 00001 between the read and the insert
    DATA(repository) = NEW ltd_contested_repository( lost_races = 1 ).

    cut = NEW zcl_da_variants( repository     = repository
                               system_context = NEW ltd_fixed_system_context( ) ).

    " when
    cut->set_variant( parameter_id = test_parameter
                      program_name = test_program
                      field_value  = 'A' ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = '00002'
        act = repository->stored[ 1 ]-counter
        msg = `A taken counter must be replaced by the next free one` ).

  ENDMETHOD.


  METHOD given_all_lost_then_message.

    " given - whatever counter is tried, somebody else has it
    DATA(repository) = NEW ltd_contested_repository( lost_races = 100 ).

    " when
    TRY.
        cut = NEW zcl_da_variants( repository     = repository
                                   system_context = NEW ltd_fixed_system_context( ) ).

        cut->set_variant( parameter_id = test_parameter
                          program_name = test_program
                          field_value  = 'A' ).

        cl_abap_unit_assert=>fail( msg = `An append that finds no free counter must be reported` ).

      CATCH zcx_da_variants INTO DATA(error).
        " then
        cl_abap_unit_assert=>assert_equals(
            exp = zcx_da_variants=>counter_not_secured-msgno
            act = error->if_t100_message~t100key-msgno
            msg = `The lost races must be named as the cause` ).
    ENDTRY.

    cl_abap_unit_assert=>assert_equals(
        exp = 5
        act = repository->attempts
        msg = `An append must give up after five attempts, not run forever` ).

  ENDMETHOD.


  METHOD given_half_range_then_empty.

    " given - the first line converts, the second does not
    insert_variant( counter = '00001' value = '1000' ).
    insert_variant( counter = '00002' value = 'ABC' ).

    " when
    DATA number_range TYPE RANGE OF i.

    TRY.
        cut->get_variant( EXPORTING parameter_id = test_parameter
                                    program_name = test_program
                          IMPORTING range        = number_range ).

        cl_abap_unit_assert=>fail( msg = `A value that does not fit must be reported` ).

      CATCH zcx_da_variants.
        " then
        cl_abap_unit_assert=>assert_initial(
            act = number_range
            msg = `Half a range would select too little without anybody noticing` ).
    ENDTRY.

  ENDMETHOD.


  METHOD given_half_values_then_empty.

    " given - the first line converts, the second does not
    insert_variant( counter = '00001' value = '1000' ).
    insert_variant( counter = '00002' value = 'ABC' ).

    " when
    DATA numbers TYPE STANDARD TABLE OF i WITH EMPTY KEY.

    TRY.
        cut->get_variant( EXPORTING parameter_id = test_parameter
                                    program_name = test_program
                          IMPORTING values       = numbers ).

        cl_abap_unit_assert=>fail( msg = `A value that does not fit must be reported` ).

      CATCH zcx_da_variants.
        " then
        cl_abap_unit_assert=>assert_initial(
            act = numbers
            msg = `Half a value table must not reach the caller` ).
    ENDTRY.

  ENDMETHOD.


  METHOD given_int_range_then_error.

    " given - a stored value that is not a number
    insert_variant( value = 'ABC' ).

    " when - the caller works with a numeric range
    TRY.
        DATA number_range TYPE RANGE OF i.

        cut->get_variant( EXPORTING parameter_id = test_parameter
                                    program_name = test_program
                          IMPORTING range        = number_range ).

        cl_abap_unit_assert=>fail(
            msg = 'A value that does not fit the caller range must be reported' ).

      CATCH zcx_da_variants.
        " then - expected, today the conversion error escapes as a short dump
    ENDTRY.

  ENDMETHOD.


  METHOD given_int_values_then_error.

    " given - a stored value that is not a number
    insert_variant( value = 'ABC' ).

    " when - the caller works with a numeric value table
    TRY.
        DATA numbers TYPE STANDARD TABLE OF i WITH EMPTY KEY.

        cut->get_variant( EXPORTING parameter_id = test_parameter
                                    program_name = test_program
                          IMPORTING values       = numbers ).

        cl_abap_unit_assert=>fail(
            msg = 'A value that does not fit the caller table must be reported' ).

      CATCH zcx_da_variants.
        " then - expected, today the conversion error escapes as a short dump
    ENDTRY.

  ENDMETHOD.


  METHOD given_bad_high_then_error.

    " given - a lower bound that converts and an upper bound that does not
    insert_variant( value      = '1000'
                    high_value = 'ABC'
                    option     = 'BT' ).

    " when
    TRY.
        DATA number_range TYPE RANGE OF i.

        cut->get_variant( EXPORTING parameter_id = test_parameter
                                    program_name = test_program
                          IMPORTING range        = number_range ).

        cl_abap_unit_assert=>fail(
            msg = 'An upper bound that does not fit the caller range must be reported' ).

      CATCH zcx_da_variants.
        " then - expected, today the conversion error escapes as a short dump
    ENDTRY.

  ENDMETHOD.


  METHOD given_mixed_map_els_then_error.

    " given - one parameter, two rows, two different mapping data elements
    insert_variant( counter         = '00001'
                    value           = 'A'
                    mapping_value   = 'I'
                    mapping_data_el = sign_el ).

    insert_variant( counter         = '00002'
                    value           = 'B'
                    mapping_value   = 'DESCRIPTION'
                    mapping_data_el = descr_el ).

    " when
    TRY.
        DATA mapping_values TYPE REF TO data.

        cut->get_variant( EXPORTING parameter_id   = test_parameter
                                    program_name   = test_program
                          IMPORTING mapping_values = mapping_values ).

        cl_abap_unit_assert=>fail(
            msg = 'Mixed mapping data elements in one parameter must be rejected' ).

      CATCH zcx_da_variants.
        " then - expected, today row two is silently truncated to one character
    ENDTRY.

  ENDMETHOD.


  METHOD given_late_map_el_then_typed.

    " given - only the second row maps anything, and it carries the type
    insert_variant( counter = '00001'
                    value   = 'A' ).

    insert_variant( counter         = '00002'
                    value           = 'B'
                    mapping_value   = 'MAPPED'
                    mapping_data_el = descr_el ).

    " when
    DATA mapping_values TYPE REF TO data.

    cut->get_variant( EXPORTING parameter_id   = test_parameter
                                program_name   = test_program
                      IMPORTING mapping_values = mapping_values ).

    " then - the column must use ZDE_DA_DESCR, not the 255 character fallback
    DATA reference TYPE zde_da_descr.

    cl_abap_unit_assert=>assert_equals(
        exp = cl_abap_typedescr=>describe_by_data( reference )->length
        act = mapping_column_length( mapping_values = mapping_values
                                     column         = `MAPPING_VALUE` )
        msg = 'MAPPING_VALUE must be typed from the first row that maps a value' ).

  ENDMETHOD.


  METHOD given_eq_with_high_then_error.

    " when - an upper bound on an option that has no upper bound
    TRY.
        cut->set_variant( parameter_id = test_parameter
                          program_name = test_program
                          field_value  = '1000'
                          high_value   = '2000'
                          option       = zcl_da_variants=>opt_eq ).

        cl_abap_unit_assert=>fail(
            msg = 'An upper bound without a range option must be rejected' ).

      CATCH zcx_da_variants.
        " then - expected, the Fiori application already rejects this
    ENDTRY.

  ENDMETHOD.


  METHOD given_no_parameter_then_error.

    " when
    TRY.
        cut->set_variant( parameter_id = space
                          program_name = test_program
                          field_value  = '1000' ).

        cl_abap_unit_assert=>fail(
            msg = 'A variant without a parameter id must be rejected' ).

      CATCH zcx_da_variants.
        " then - expected, Parameterid is mandatory in the behaviour definition
    ENDTRY.

  ENDMETHOD.


  METHOD given_no_value_then_error.

    " when
    TRY.
        cut->set_variant( parameter_id = test_parameter
                          program_name = test_program
                          field_value  = space ).

        cl_abap_unit_assert=>fail(
            msg = 'A variant without a value must be rejected' ).

      CATCH zcx_da_variants.
        " then - expected, Value is mandatory in the behaviour definition
    ENDTRY.

  ENDMETHOD.


  METHOD given_no_counter_then_message.

    " given - the last counter of the parameter is already allocated
    insert_variant( value = 'STORED' counter = highest_ctr ).

    " when
    TRY.
        cut->set_variant( parameter_id = test_parameter
                          program_name = test_program
                          field_value  = 'NEW' ).

        cl_abap_unit_assert=>fail( msg = 'An append that cannot be numbered must be rejected' ).

      CATCH zcx_da_variants INTO DATA(counter_error).
        " then
        cl_abap_unit_assert=>assert_equals(
            exp = zcx_da_variants=>counter_exhausted-msgno
            act = counter_error->if_t100_message~t100key-msgno
            msg = `An exhausted counter must be reported as such` ).
    ENDTRY.

  ENDMETHOD.


  METHOD given_mixed_map_then_message.

    " given - one parameter, two rows, two different mapping data elements
    insert_variant( counter         = '00001'
                    value           = 'A'
                    mapping_value   = 'I'
                    mapping_data_el = sign_el ).

    insert_variant( counter         = '00002'
                    value           = 'B'
                    mapping_value   = 'DESCRIPTION'
                    mapping_data_el = descr_el ).

    " when
    TRY.
        DATA mapping_values TYPE REF TO data.

        cut->get_variant( EXPORTING parameter_id   = test_parameter
                                    program_name   = test_program
                          IMPORTING mapping_values = mapping_values ).

        cl_abap_unit_assert=>fail( msg = 'Mixed mapping data elements must be rejected' ).

      CATCH zcx_da_variants INTO DATA(mapping_error).
        " then
        cl_abap_unit_assert=>assert_equals(
            exp = zcx_da_variants=>inconsistent_mapping_elements-msgno
            act = mapping_error->if_t100_message~t100key-msgno
            msg = `Mixed mapping data elements must be reported as such` ).
    ENDTRY.

  ENDMETHOD.


  METHOD insert_variant.

    sql_environment->insert_test_data( VALUE zcl_da_variants=>ty_variants(
      ( progname        = test_program
        parameterid     = test_parameter
        counter         = counter
        is_active       = abap_true
        sign            = sign
        opt             = option
        value           = value
        high_value      = high_value
        data_element    = data_element
        mapping_value   = mapping_value
        mapping_data_el = mapping_data_el ) ) ).

  ENDMETHOD.


  METHOD insert_draft.

    sql_environment->insert_test_data( VALUE ty_drafts(
      ( progname    = test_program
        parameterid = test_parameter
        counter     = counter ) ) ).

  ENDMETHOD.


  METHOD read_row.

    SELECT SINGLE FROM ztda_variants
      FIELDS progname, parameterid, counter, is_active, sign, opt,
             value, high_value, data_element, mapping_value, mapping_data_el,
             description, created_by, created_at
      WHERE progname    = @test_program
        AND parameterid = @test_parameter
        AND counter     = @counter
      INTO CORRESPONDING FIELDS OF @result.

  ENDMETHOD.


  METHOD count_rows.

    SELECT FROM ztda_variants
      FIELDS COUNT( * )
      WHERE progname    = @test_program
        AND parameterid = @test_parameter
      INTO @result.

  ENDMETHOD.


  METHOD mapping_column_length.

    FIELD-SYMBOLS <pairs> TYPE STANDARD TABLE.
    ASSIGN mapping_values->* TO <pairs>.

    DATA(table_type) = CAST cl_abap_tabledescr( cl_abap_typedescr=>describe_by_data( <pairs> ) ).
    DATA(line_type)  = CAST cl_abap_structdescr( table_type->get_table_line_type( ) ).

    result = line_type->get_component_type( CONV #( column ) )->length.

  ENDMETHOD.

ENDCLASS.


"! Describes the type check that {@link ZCL_DA_VARIANTS} must run on write.
"! <p>A configuration framework is only useful if what set_variant( ) accepts can
"! be read back by get_variant( ). Today a value that does not fit its configured
"! data element is stored without a word and only surfaces months later, on read,
"! in whatever program happens to ask for it first.</p>
"! <p>Three losses happen silently and none of them raises anything at runtime:</p>
"! <ul>
"! <li><em>NUMC</em> keeps the digits of the source and drops everything else,
"! so 'ABC' becomes 00000.</li>
"! <li><em>CHAR</em> truncates on the right, so 'IE' in a one character element
"! becomes 'I'.</li>
"! <li><em>DATS</em> is character like, so 20240230 is copied in as a date that
"! does not exist.</li>
"! </ul>
"! <p>The guard tests at the end are the other half of the contract: the check
"! must not start rejecting values that are perfectly storable.</p>
CLASS ltc_value_types DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.

    CLASS-DATA sql_environment TYPE REF TO if_osql_test_environment.
    DATA       cut             TYPE REF TO zif_da_variants.

    CONSTANTS test_program   TYPE zif_da_variants=>ty_progname    VALUE 'TEST_PROG'      ##NO_TEXT.
    CONSTANTS test_parameter TYPE zif_da_variants=>ty_parameterid VALUE 'UNIT_TEST'      ##NO_TEXT.
    CONSTANTS numc_el        TYPE zif_da_variants=>ty_data_el     VALUE 'ZDE_DA_COUNTER' ##NO_TEXT.
    CONSTANTS char1_el       TYPE zif_da_variants=>ty_data_el     VALUE 'ZDE_DA_SIGN'    ##NO_TEXT.
    CONSTANTS int_el         TYPE zif_da_variants=>ty_data_el     VALUE 'INT4'           ##NO_TEXT.
    CONSTANTS date_el        TYPE zif_da_variants=>ty_data_el     VALUE 'DATUM'          ##NO_TEXT.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup RAISING cx_static_check.

    " ----- values that cannot survive their configured type -----------------
    "! Text in a NUMC element is filtered down to zeros, so it must be rejected.
    METHODS given_text_in_numc_then_error  FOR TESTING.
    "! A value longer than its CHAR element is truncated, so it must be rejected.
    METHODS given_long_value_then_error    FOR TESTING.
    "! Text in an integer element must be rejected on write, not on read.
    METHODS given_text_in_int_then_error   FOR TESTING.
    "! A date that does not exist in the calendar must be rejected.
    METHODS given_bad_date_then_error      FOR TESTING.
    "! The upper bound is stored in the same type and must be checked too.
    METHODS given_bad_high_then_error      FOR TESTING.
    "! The mapping value must fit its own mapping data element.
    METHODS given_bad_map_value_then_error FOR TESTING.

    " ----- values that must keep working ------------------------------------
    "! A value that fits its element exactly must be stored.
    METHODS given_fitting_value_then_kept  FOR TESTING RAISING cx_static_check.
    "! Leading zeros added by NUMC are not a loss and must not be rejected.
    METHODS given_numc_zeros_then_kept     FOR TESTING RAISING cx_static_check.
    "! A real leap day must be accepted.
    METHODS given_valid_date_then_kept     FOR TESTING RAISING cx_static_check.
    "! Without a data element the native column type holds anything.
    METHODS given_no_element_then_kept     FOR TESTING RAISING cx_static_check.

    " ----- helpers ----------------------------------------------------------
    METHODS read_row
      RETURNING VALUE(result) TYPE ztda_variants.

ENDCLASS.


CLASS ltc_value_types IMPLEMENTATION.

  METHOD class_setup.
    sql_environment = cl_osql_test_environment=>create(
                          i_dependency_list = VALUE #( ( 'ZTDA_VARIANTS' )
                                                       ( 'ZTDA_VARIANTS_D' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    sql_environment->destroy( ).
  ENDMETHOD.

  METHOD setup.
    sql_environment->clear_doubles( ).
    cut = NEW zcl_da_variants( system_context = NEW ltd_fixed_system_context( ) ).
  ENDMETHOD.


  METHOD given_text_in_numc_then_error.

    TRY.
        cut->set_variant( parameter_id = test_parameter
                          program_name = test_program
                          field_value  = 'ABC'
                          data_element = numc_el ).

        cl_abap_unit_assert=>fail(
            msg = 'Text in a NUMC element is filtered to zeros and must be rejected' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD given_long_value_then_error.

    TRY.
        cut->set_variant( parameter_id = test_parameter
                          program_name = test_program
                          field_value  = 'IE'
                          data_element = char1_el ).

        cl_abap_unit_assert=>fail(
            msg = 'A value longer than its CHAR element is truncated and must be rejected' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD given_text_in_int_then_error.

    TRY.
        cut->set_variant( parameter_id = test_parameter
                          program_name = test_program
                          field_value  = 'ABC'
                          data_element = int_el ).

        cl_abap_unit_assert=>fail(
            msg = 'Text in an integer element must be rejected on write' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD given_bad_date_then_error.

    TRY.
        " the 30th of February exists in no year
        cut->set_variant( parameter_id = test_parameter
                          program_name = test_program
                          field_value  = '20240230'
                          data_element = date_el ).

        cl_abap_unit_assert=>fail(
            msg = 'A date that does not exist must be rejected' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD given_bad_high_then_error.

    TRY.
        cut->set_variant( parameter_id = test_parameter
                          program_name = test_program
                          field_value  = '1000'
                          high_value   = 'ABC'
                          option       = zcl_da_variants=>opt_bt
                          data_element = numc_el ).

        cl_abap_unit_assert=>fail(
            msg = 'The upper bound must fit the configured element as well' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD given_bad_map_value_then_error.

    TRY.
        cut->set_variant( parameter_id         = test_parameter
                          program_name         = test_program
                          field_value          = 'A'
                          mapping_field_value  = 'LONG'
                          mapping_data_element = char1_el ).

        cl_abap_unit_assert=>fail(
            msg = 'The mapping value must fit its own mapping data element' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD given_fitting_value_then_kept.

    " when
    cut->set_variant( parameter_id = test_parameter
                      program_name = test_program
                      field_value  = 'I'
                      data_element = char1_el ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = 'I'
        act = read_row( )-value
        msg = 'A value that fits its element exactly must be stored' ).

  ENDMETHOD.


  METHOD given_numc_zeros_then_kept.

    " when - NUMC pads to 01000, which is the same number, not a loss
    cut->set_variant( parameter_id = test_parameter
                      program_name = test_program
                      field_value  = '1000'
                      data_element = numc_el ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = '1000'
        act = read_row( )-value
        msg = 'Leading zeros added by NUMC must not make a value invalid' ).

  ENDMETHOD.


  METHOD given_valid_date_then_kept.

    " when - 2024 is a leap year, so the 29th of February exists
    cut->set_variant( parameter_id = test_parameter
                      program_name = test_program
                      field_value  = '20240229'
                      data_element = date_el ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = '20240229'
        act = read_row( )-value
        msg = 'A real leap day must be accepted' ).

  ENDMETHOD.


  METHOD given_no_element_then_kept.

    " given - no data element means the native 255 character column type
    DATA(long_value) = CONV zif_da_variants=>ty_value( repeat( val = 'X' occ = 200 ) ).

    " when
    cut->set_variant( parameter_id = test_parameter
                      program_name = test_program
                      field_value  = long_value ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = long_value
        act = read_row( )-value
        msg = 'Without a data element every value must still be storable' ).

  ENDMETHOD.


  METHOD read_row.

    SELECT SINGLE FROM ztda_variants
      FIELDS progname, parameterid, counter, is_active, sign, opt,
             value, high_value, data_element, mapping_value, mapping_data_el,
             description
      WHERE progname    = @test_program
        AND parameterid = @test_parameter
        AND counter     = '00001'
      INTO CORRESPONDING FIELDS OF @result.

  ENDMETHOD.

ENDCLASS.


"! Covers map_value( ), which classifies a value against the rules of a parameter.
"! <p>The rules are the same rows get_variant( ) turns into a range, read the other
"! way round: instead of asking which values are in scope, the caller asks which
"! bucket one value falls into.</p>
"! <p>The comparison has to run in the configured DDIC type. On the stored 255
"! character strings a <em>BT 9 AND 100</em> would reject 50, because '50' sorts below
"! '9'. That is what {@link given_numeric_bt_then_typed} pins down.</p>
CLASS ltc_mapping DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.

    CLASS-DATA sql_environment TYPE REF TO if_osql_test_environment.
    DATA       cut             TYPE REF TO zif_da_variants.

    CONSTANTS test_program   TYPE zif_da_variants=>ty_progname    VALUE 'TEST_PROG'      ##NO_TEXT.
    CONSTANTS test_parameter TYPE zif_da_variants=>ty_parameterid VALUE 'UNIT_TEST'      ##NO_TEXT.
    CONSTANTS numc_el        TYPE zif_da_variants=>ty_data_el     VALUE 'ZDE_DA_COUNTER' ##NO_TEXT.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup RAISING cx_static_check.

    " ----- the operators ----------------------------------------------------
    "! An EQ rule maps the value it names.
    METHODS given_eq_then_mapped          FOR TESTING RAISING cx_static_check.
    "! A value no rule answers for must be reported as unmatched.
    METHODS given_no_rule_then_unmatched  FOR TESTING RAISING cx_static_check.
    "! A call without a match must not leave the answer of the call before it behind.
    METHODS given_no_rule_then_cleared    FOR TESTING RAISING cx_static_check.
    "! Regression: BT must compare in the DDIC type, not on the stored string.
    METHODS given_numeric_bt_then_typed   FOR TESTING RAISING cx_static_check.
    "! A value outside the bounds of a BT rule must not map.
    METHODS given_outside_bt_then_no_map  FOR TESTING RAISING cx_static_check.
    "! GE answers for everything from its bound upwards.
    METHODS given_ge_then_mapped          FOR TESTING RAISING cx_static_check.
    "! A CP rule matches character wise, wildcards included.
    METHODS given_pattern_then_mapped     FOR TESTING RAISING cx_static_check.

    " ----- order and exclusion ----------------------------------------------
    "! An exclude rule that answers first punches a hole into the range behind it.
    METHODS given_excluded_then_no_map    FOR TESTING RAISING cx_static_check.
    "! The same configuration must still map everything the hole does not cover.
    METHODS given_not_excluded_then_map   FOR TESTING RAISING cx_static_check.
    "! With two overlapping rules the lower counter decides.
    METHODS given_overlap_then_first_wins FOR TESTING RAISING cx_static_check.

    " ----- typing and error paths -------------------------------------------
    "! The mapping value arrives converted into the caller's own type.
    METHODS given_typed_target_then_conv  FOR TESTING RAISING cx_static_check.
    "! A mapping value the caller variable cannot hold must be reported.
    METHODS given_unfit_target_then_err   FOR TESTING.
    "! One variable may carry the input in and the mapping value out.
    METHODS given_same_variable_then_map  FOR TESTING RAISING cx_static_check.
    "! An unknown parameter must raise instead of reporting no match.
    METHODS given_unknown_param_then_err  FOR TESTING.

    " ----- helpers ----------------------------------------------------------
    METHODS insert_variant
      IMPORTING counter       TYPE zif_da_variants=>ty_counter DEFAULT '00001'
                sign          TYPE zde_da_sign                 DEFAULT 'I'
                option        TYPE zde_da_opt                  DEFAULT 'EQ'
                value         TYPE zif_da_variants=>ty_value   OPTIONAL
                high_value    TYPE zif_da_variants=>ty_value   OPTIONAL
                mapping_value TYPE zif_da_variants=>ty_value   OPTIONAL
                data_element  TYPE zif_da_variants=>ty_data_el OPTIONAL.

ENDCLASS.


CLASS ltc_mapping IMPLEMENTATION.

  METHOD class_setup.
    sql_environment = cl_osql_test_environment=>create(
                          i_dependency_list = VALUE #( ( 'ZTDA_VARIANTS' )
                                                       ( 'ZTDA_VARIANTS_D' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    sql_environment->destroy( ).
  ENDMETHOD.

  METHOD setup.
    sql_environment->clear_doubles( ).
    cut = NEW zcl_da_variants( system_context = NEW ltd_fixed_system_context( ) ).
  ENDMETHOD.


  METHOD given_eq_then_mapped.

    " given
    insert_variant( value = 'CUST_STD' mapping_value = 'OR' ).

    " when
    DATA mapped TYPE zif_da_variants=>ty_value.
    cut->map_value( EXPORTING parameter_id  = test_parameter
                              program_name  = test_program
                              input         = 'CUST_STD'
                    IMPORTING mapping_value = mapped
                              matched       = DATA(matched) ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = abap_true
        act = matched
        msg = `An EQ rule must map the value it names` ).

    cl_abap_unit_assert=>assert_equals(
        exp = 'OR'
        act = mapped
        msg = `An EQ rule must map the value it names` ).

  ENDMETHOD.


  METHOD given_no_rule_then_unmatched.

    " given
    insert_variant( value = 'CUST_STD' mapping_value = 'OR' ).

    " when
    DATA mapped TYPE zif_da_variants=>ty_value.
    cut->map_value( EXPORTING parameter_id  = test_parameter
                              program_name  = test_program
                              input         = 'SOMETHING_ELSE'
                    IMPORTING mapping_value = mapped
                              matched       = DATA(matched) ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = abap_false
        act = matched
        msg = 'A value no rule answers for must be reported as unmatched' ).

  ENDMETHOD.


  METHOD given_no_rule_then_cleared.

    " given - a caller in a loop, the call before has filled its variables
    insert_variant( value = 'CUST_STD' mapping_value = 'OR' ).

    DATA(mapped)  = CONV zif_da_variants=>ty_value( 'OR' ).
    DATA(matched) = abap_true.

    " when
    cut->map_value( EXPORTING parameter_id  = test_parameter
                              program_name  = test_program
                              input         = 'SOMETHING_ELSE'
                    IMPORTING mapping_value = mapped
                              matched       = matched ).

    " then
    cl_abap_unit_assert=>assert_initial(
        act = mapped
        msg = `The mapping value of an earlier match must not survive` ).

    cl_abap_unit_assert=>assert_equals(
        exp = abap_false
        act = matched
        msg = `An earlier match must not be reported again` ).

  ENDMETHOD.


  METHOD given_numeric_bt_then_typed.

    " given - on the stored strings '50' sorts below '9', in NUMC it does not
    insert_variant( option       = 'BT'
                    value        = '9'
                    high_value   = '100'
                    mapping_value = 'MID'
                    data_element = numc_el ).

    " when
    DATA mapped TYPE zif_da_variants=>ty_value.
    cut->map_value( EXPORTING parameter_id  = test_parameter
                              program_name  = test_program
                              input         = '50'
                    IMPORTING mapping_value = mapped
                              matched       = DATA(matched) ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = abap_true
        act = matched
        msg = `BT must compare in the DDIC type, not on the stored string` ).

    cl_abap_unit_assert=>assert_equals(
        exp = 'MID'
        act = mapped
        msg = `BT must compare in the DDIC type, not on the stored string` ).

  ENDMETHOD.


  METHOD given_outside_bt_then_no_map.

    " given
    insert_variant( option        = 'BT'
                    value         = '9'
                    high_value    = '100'
                    mapping_value = 'MID'
                    data_element  = numc_el ).

    " when
    cut->map_value( EXPORTING parameter_id = test_parameter
                              program_name = test_program
                              input        = '500'
                    IMPORTING matched      = DATA(matched) ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = abap_false
        act = matched
        msg = 'A value outside the bounds must not map' ).

  ENDMETHOD.


  METHOD given_ge_then_mapped.

    " given
    insert_variant( option        = 'GE'
                    value         = '100'
                    mapping_value = 'LARGE'
                    data_element  = numc_el ).

    " when
    DATA mapped TYPE zif_da_variants=>ty_value.
    cut->map_value( EXPORTING parameter_id  = test_parameter
                              program_name  = test_program
                              input         = '250'
                    IMPORTING mapping_value = mapped
                              matched       = DATA(matched) ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = abap_true
        act = matched
        msg = `GE must answer for everything from its bound upwards` ).

    cl_abap_unit_assert=>assert_equals(
        exp = 'LARGE'
        act = mapped
        msg = `GE must answer for everything from its bound upwards` ).

  ENDMETHOD.


  METHOD given_pattern_then_mapped.

    " given
    insert_variant( option        = 'CP'
                    value         = 'CUST*'
                    mapping_value = 'CUSTOMER' ).

    " when
    DATA mapped TYPE zif_da_variants=>ty_value.
    cut->map_value( EXPORTING parameter_id  = test_parameter
                              program_name  = test_program
                              input         = 'CUST_RETURN'
                    IMPORTING mapping_value = mapped
                              matched       = DATA(matched) ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = abap_true
        act = matched
        msg = `A CP rule must match character wise, wildcards included` ).

    cl_abap_unit_assert=>assert_equals(
        exp = 'CUSTOMER'
        act = mapped
        msg = `A CP rule must match character wise, wildcards included` ).

  ENDMETHOD.


  METHOD given_excluded_then_no_map.

    " given - a hole is punched first, the range that maps follows behind it
    insert_variant( counter      = '00001'
                    sign         = 'E'
                    option       = 'EQ'
                    value        = '1500'
                    data_element = numc_el ).

    insert_variant( counter       = '00002'
                    option        = 'BT'
                    value         = '1000'
                    high_value    = '1999'
                    mapping_value = 'NORTH'
                    data_element  = numc_el ).

    " when
    cut->map_value( EXPORTING parameter_id = test_parameter
                              program_name = test_program
                              input        = '1500'
                    IMPORTING matched      = DATA(matched) ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = abap_false
        act = matched
        msg = 'An exclude rule that answers first must stop the search' ).

  ENDMETHOD.


  METHOD given_not_excluded_then_map.

    " given - the same configuration as the hole test
    insert_variant( counter      = '00001'
                    sign         = 'E'
                    option       = 'EQ'
                    value        = '1500'
                    data_element = numc_el ).

    insert_variant( counter       = '00002'
                    option        = 'BT'
                    value         = '1000'
                    high_value    = '1999'
                    mapping_value = 'NORTH'
                    data_element  = numc_el ).

    " when
    DATA mapped TYPE zif_da_variants=>ty_value.
    cut->map_value( EXPORTING parameter_id  = test_parameter
                              program_name  = test_program
                              input         = '1200'
                    IMPORTING mapping_value = mapped
                              matched       = DATA(matched) ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = abap_true
        act = matched
        msg = `The hole must not swallow the rest of the range` ).

    cl_abap_unit_assert=>assert_equals(
        exp = 'NORTH'
        act = mapped
        msg = `The hole must not swallow the rest of the range` ).

  ENDMETHOD.


  METHOD given_overlap_then_first_wins.

    " given - both rules answer for 50
    insert_variant( counter       = '00001'
                    option        = 'BT'
                    value         = '1'
                    high_value    = '99'
                    mapping_value = 'FIRST'
                    data_element  = numc_el ).

    insert_variant( counter       = '00002'
                    option        = 'BT'
                    value         = '1'
                    high_value    = '999'
                    mapping_value = 'SECOND'
                    data_element  = numc_el ).

    " when
    DATA mapped TYPE zif_da_variants=>ty_value.
    cut->map_value( EXPORTING parameter_id  = test_parameter
                              program_name  = test_program
                              input         = '50'
                    IMPORTING mapping_value = mapped ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = 'FIRST'
        act = mapped
        msg = 'With overlapping rules the lower counter must decide' ).

  ENDMETHOD.


  METHOD given_typed_target_then_conv.

    " given
    insert_variant( value = 'CUST_STD' mapping_value = '1000' ).

    " when - the caller keeps the mapping value in a number
    DATA order_type TYPE i.
    cut->map_value( EXPORTING parameter_id  = test_parameter
                              program_name  = test_program
                              input         = 'CUST_STD'
                    IMPORTING mapping_value = order_type ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = 1000
        act = order_type
        msg = 'The mapping value must arrive in the caller own type' ).

  ENDMETHOD.


  METHOD given_unfit_target_then_err.

    " given
    insert_variant( value = 'CUST_STD' mapping_value = 'ABC' ).

    " when - the caller keeps the mapping value in a number
    DATA order_type TYPE i.

    TRY.
        cut->map_value( EXPORTING parameter_id  = test_parameter
                                  program_name  = test_program
                                  input         = 'CUST_STD'
                        IMPORTING mapping_value = order_type ).

        cl_abap_unit_assert=>fail( msg = `A mapping value that does not fit must be reported` ).

      CATCH zcx_da_variants INTO DATA(error).
        " then
        cl_abap_unit_assert=>assert_equals(
            exp = zcx_da_variants=>conversion_failed-msgno
            act = error->if_t100_message~t100key-msgno
            msg = `The conversion must be named as the cause` ).
    ENDTRY.

  ENDMETHOD.


  METHOD given_same_variable_then_map.

    " given
    insert_variant( value = 'CUST_STD' mapping_value = 'OR' ).

    " when - the caller translates its order type in place
    DATA(order_type) = CONV zif_da_variants=>ty_value( 'CUST_STD' ).
    cut->map_value( EXPORTING parameter_id  = test_parameter
                              program_name  = test_program
                              input         = order_type
                    IMPORTING mapping_value = order_type
                              matched       = DATA(matched) ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = abap_true
        act = matched
        msg = `Clearing the result must not clear the value to classify` ).

    cl_abap_unit_assert=>assert_equals(
        exp = 'OR'
        act = order_type
        msg = `The mapping value must replace the input in the same variable` ).

  ENDMETHOD.


  METHOD given_unknown_param_then_err.

    TRY.
        cut->map_value( EXPORTING parameter_id = 'DOES_NOT_EXIST'
                                  program_name = test_program
                                  input        = 'A'
                        IMPORTING matched      = DATA(matched) ) ##NEEDED.

        cl_abap_unit_assert=>fail( msg = 'An unknown parameter must raise ZCX_DA_VARIANTS' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD insert_variant.

    sql_environment->insert_test_data( VALUE zcl_da_variants=>ty_variants(
      ( progname      = test_program
        parameterid   = test_parameter
        counter       = counter
        is_active     = abap_true
        sign          = sign
        opt           = option
        value         = value
        high_value    = high_value
        mapping_value = mapping_value
        data_element  = data_element ) ) ).

  ENDMETHOD.

ENDCLASS.


"! Covers delete_variant( ), the counterpart of set_variant( ).
"! <p>Removing rows that are not there is not an error, so that a seed or cleanup
"! script can run twice without special casing.</p>
CLASS ltc_delete DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.

    CLASS-DATA sql_environment TYPE REF TO if_osql_test_environment.
    DATA       cut             TYPE REF TO zif_da_variants.

    CONSTANTS test_program    TYPE zif_da_variants=>ty_progname    VALUE 'TEST_PROG' ##NO_TEXT.
    CONSTANTS test_parameter  TYPE zif_da_variants=>ty_parameterid VALUE 'UNIT_TEST' ##NO_TEXT.
    CONSTANTS other_parameter TYPE zif_da_variants=>ty_parameterid VALUE 'OTHER'     ##NO_TEXT.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup RAISING cx_static_check.

    "! A named counter removes exactly that row.
    METHODS given_counter_then_one_gone   FOR TESTING RAISING cx_static_check.
    "! Without a counter the whole parameter is removed.
    METHODS given_no_counter_then_all     FOR TESTING RAISING cx_static_check.
    "! Removing what is not there must report nothing, not raise.
    METHODS given_unknown_then_zero       FOR TESTING RAISING cx_static_check.
    "! Another parameter must survive untouched.
    METHODS given_delete_then_others_kept FOR TESTING RAISING cx_static_check.
    "! A removed variant must no longer be readable.
    METHODS given_deleted_then_not_read   FOR TESTING.
    "! Without a parameter the call must be refused.
    METHODS given_no_parameter_then_error FOR TESTING.

    METHODS insert_variant
      IMPORTING counter      TYPE zif_da_variants=>ty_counter     DEFAULT '00001'
                parameter_id TYPE zif_da_variants=>ty_parameterid DEFAULT test_parameter.

    METHODS count_rows
      IMPORTING parameter_id  TYPE zif_da_variants=>ty_parameterid DEFAULT test_parameter
      RETURNING VALUE(result) TYPE i.

ENDCLASS.


CLASS ltc_delete IMPLEMENTATION.

  METHOD class_setup.
    sql_environment = cl_osql_test_environment=>create(
                          i_dependency_list = VALUE #( ( 'ZTDA_VARIANTS' )
                                                       ( 'ZTDA_VARIANTS_D' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    sql_environment->destroy( ).
  ENDMETHOD.

  METHOD setup.
    sql_environment->clear_doubles( ).
    cut = NEW zcl_da_variants( system_context = NEW ltd_fixed_system_context( ) ).
  ENDMETHOD.


  METHOD given_counter_then_one_gone.

    " given - two rows have to stay, a delete that hits the others changes both numbers
    insert_variant( counter = '00001' ).
    insert_variant( counter = '00002' ).
    insert_variant( counter = '00003' ).

    " when
    DATA(removed) = cut->delete_variant( parameter_id = test_parameter
                                         program_name = test_program
                                         counter      = '00002' ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = |1{ 2 }|
        act = |{ removed }{ count_rows( ) }|
        msg = 'A named counter must remove exactly that row' ).

  ENDMETHOD.


  METHOD given_no_counter_then_all.

    " given
    insert_variant( counter = '00001' ).
    insert_variant( counter = '00002' ).
    insert_variant( counter = '00003' ).

    " when
    DATA(removed) = cut->delete_variant( parameter_id = test_parameter
                                         program_name = test_program ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = |3{ 0 }|
        act = |{ removed }{ count_rows( ) }|
        msg = 'Without a counter the whole parameter must be removed' ).

  ENDMETHOD.


  METHOD given_unknown_then_zero.

    " when - nothing was ever stored under this counter
    DATA(removed) = cut->delete_variant( parameter_id = test_parameter
                                         program_name = test_program
                                         counter      = '00099' ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = 0
        act = removed
        msg = 'Removing what is not there must report nothing, not raise' ).

  ENDMETHOD.


  METHOD given_delete_then_others_kept.

    " given
    insert_variant( counter = '00001' parameter_id = test_parameter ).
    insert_variant( counter = '00001' parameter_id = other_parameter ).

    " when
    cut->delete_variant( parameter_id = test_parameter
                         program_name = test_program ).

    " then
    cl_abap_unit_assert=>assert_equals(
        exp = 1
        act = count_rows( other_parameter )
        msg = 'Another parameter must survive untouched' ).

  ENDMETHOD.


  METHOD given_deleted_then_not_read.

    " given
    TRY.
        insert_variant( ).
        cut->delete_variant( parameter_id = test_parameter
                             program_name = test_program ).

      CATCH zcx_da_variants INTO DATA(delete_error).
        cl_abap_unit_assert=>fail( msg = delete_error->get_text( ) ).
    ENDTRY.

    " when
    TRY.
        DATA value TYPE zif_da_variants=>ty_value.
        cut->get_variant( EXPORTING parameter_id = test_parameter
                                    program_name = test_program
                          IMPORTING field_value  = value ).

        cl_abap_unit_assert=>fail( msg = 'A removed variant must no longer be readable' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD given_no_parameter_then_error.

    TRY.
        cut->delete_variant( parameter_id = space
                             program_name = test_program ).

        cl_abap_unit_assert=>fail( msg = 'A delete without a parameter must be refused' ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD insert_variant.

    sql_environment->insert_test_data( VALUE zcl_da_variants=>ty_variants(
      ( progname    = test_program
        parameterid = parameter_id
        counter     = counter
        is_active   = abap_true
        sign        = 'I'
        opt         = 'EQ'
        value       = 'A' ) ) ).

  ENDMETHOD.


  METHOD count_rows.

    SELECT FROM ztda_variants
      FIELDS COUNT( * )
      WHERE progname    = @test_program
        AND parameterid = @parameter_id
      INTO @result.

  ENDMETHOD.

ENDCLASS.
