*"* use this source file for your ABAP unit test classes

"! Covers {@link ZCL_DA_VALUE_CHECK} on its own: no database, one value at a time.
"! <p>Every refusal is checked by its message number. An unknown data element is refused
"! as well, so the bare exception would not prove that the value was the reason.</p>
CLASS ltc_value_check DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.

    DATA cut TYPE REF TO zif_da_value_check.

    CONSTANTS time_element    TYPE zif_da_variants=>ty_data_el VALUE 'XSDTIME_T'     ##NO_TEXT.
    CONSTANTS date_element    TYPE zif_da_variants=>ty_data_el VALUE 'DATUM'         ##NO_TEXT.
    CONSTANTS char1_element   TYPE zif_da_variants=>ty_data_el VALUE 'ZDE_DA_SIGN'   ##NO_TEXT.
    CONSTANTS structured_type TYPE zif_da_variants=>ty_data_el VALUE 'ZTDA_VARIANTS' ##NO_TEXT.
    CONSTANTS unknown_type    TYPE zif_da_variants=>ty_data_el VALUE 'ZDE_NO_SUCH'   ##NO_TEXT.

    METHODS setup.

    " ----- time of day --------------------------------------------------------
    "! The first and the last second of the day are times.
    METHODS given_time_limits_then_fit    FOR TESTING.
    "! One past the limit of hours, minutes or seconds is no time.
    METHODS given_past_limits_then_no     FOR TESTING.
    "! A time has six digits, neither fewer nor more.
    METHODS given_time_length_then_no     FOR TESTING.
    "! A time consists of digits only.
    METHODS given_text_in_time_then_no    FOR TESTING.

    " ----- date ---------------------------------------------------------------
    "! The first and the last day the type can hold are dates.
    METHODS given_date_limits_then_fit    FOR TESTING.
    "! Year, month and day start at one and end with the calendar.
    METHODS given_no_such_day_then_no     FOR TESTING.
    "! A year divisible by 100 is a leap year only when 400 divides it, too.
    METHODS given_century_then_leap_rule  FOR TESTING.
    "! The number of days follows the month.
    METHODS given_month_end_then_fit      FOR TESTING.
    "! A date has eight digits and nothing else.
    METHODS given_date_format_then_no     FOR TESTING.

    " ----- characters ---------------------------------------------------------
    "! Zeros that a character type cuts off are a loss, only a byte type adds them itself.
    METHODS given_cut_zeros_then_no       FOR TESTING.

    " ----- the type itself ----------------------------------------------------
    "! A type that does not exist and one that is not elementary are both refused by name.
    METHODS given_bad_type_then_named     FOR TESTING.

    "! Runs the check and returns the reason for a refusal.
    "! @parameter value        | Value to check
    "! @parameter data_element | Configured type
    "! @parameter result       | Message number, initial when the value was accepted
    METHODS refusal
      IMPORTING value         TYPE zif_da_variants=>ty_value
                data_element  TYPE zif_da_variants=>ty_data_el
      RETURNING VALUE(result) TYPE symsgno.

ENDCLASS.


CLASS ltc_value_check IMPLEMENTATION.

  METHOD setup.
    cut = NEW zcl_da_value_check( ).
  ENDMETHOD.


  METHOD given_time_limits_then_fit.

    cl_abap_unit_assert=>assert_initial(
        act = refusal( value = '000000' data_element = time_element )
        msg = `Midnight is a time` ).

    cl_abap_unit_assert=>assert_initial(
        act = refusal( value = '235959' data_element = time_element )
        msg = `The last second of the day is a time` ).

  ENDMETHOD.


  METHOD given_past_limits_then_no.

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>invalid_time-msgno
        act = refusal( value = '240000' data_element = time_element )
        msg = `The day has no hour 24` ).

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>invalid_time-msgno
        act = refusal( value = '236000' data_element = time_element )
        msg = `An hour has no minute 60` ).

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>invalid_time-msgno
        act = refusal( value = '235960' data_element = time_element )
        msg = `A minute has no second 60` ).

  ENDMETHOD.


  METHOD given_time_length_then_no.

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>invalid_time-msgno
        act = refusal( value = '12000' data_element = time_element )
        msg = `Five digits are not a time` ).

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>invalid_time-msgno
        act = refusal( value = '1200000' data_element = time_element )
        msg = `Seven digits are not a time` ).

  ENDMETHOD.


  METHOD given_text_in_time_then_no.

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>invalid_time-msgno
        act = refusal( value = '12:0:0' data_element = time_element )
        msg = `Six characters are not a time unless all of them are digits` ).

  ENDMETHOD.


  METHOD given_date_limits_then_fit.

    cl_abap_unit_assert=>assert_initial(
        act = refusal( value = '00010101' data_element = date_element )
        msg = `The first day of year 1 is a date` ).

    cl_abap_unit_assert=>assert_initial(
        act = refusal( value = '99991231' data_element = date_element )
        msg = `The last day of year 9999 is a date` ).

  ENDMETHOD.


  METHOD given_no_such_day_then_no.

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>invalid_date-msgno
        act = refusal( value = '00000101' data_element = date_element )
        msg = `There is no year 0` ).

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>invalid_date-msgno
        act = refusal( value = '20240001' data_element = date_element )
        msg = `There is no month 0` ).

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>invalid_date-msgno
        act = refusal( value = '20241301' data_element = date_element )
        msg = `There is no month 13` ).

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>invalid_date-msgno
        act = refusal( value = '20240100' data_element = date_element )
        msg = `There is no day 0` ).

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>invalid_date-msgno
        act = refusal( value = '20240431' data_element = date_element )
        msg = `April has no day 31` ).

  ENDMETHOD.


  METHOD given_century_then_leap_rule.

    cl_abap_unit_assert=>assert_initial(
        act = refusal( value = '20000229' data_element = date_element )
        msg = `2000 is a leap year, 400 divides it` ).

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>invalid_date-msgno
        act = refusal( value = '19000229' data_element = date_element )
        msg = `1900 is no leap year, 100 divides it and 400 does not` ).

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>invalid_date-msgno
        act = refusal( value = '20230229' data_element = date_element )
        msg = `2023 is no leap year, 4 does not divide it` ).

  ENDMETHOD.


  METHOD given_month_end_then_fit.

    cl_abap_unit_assert=>assert_initial(
        act = refusal( value = '20240131' data_element = date_element )
        msg = `January has 31 days` ).

    cl_abap_unit_assert=>assert_initial(
        act = refusal( value = '20230228' data_element = date_element )
        msg = `February has 28 days` ).

    cl_abap_unit_assert=>assert_initial(
        act = refusal( value = '20240430' data_element = date_element )
        msg = `April has 30 days` ).

  ENDMETHOD.


  METHOD given_date_format_then_no.

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>invalid_date-msgno
        act = refusal( value = '2024010' data_element = date_element )
        msg = `Seven digits are not a date` ).

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>invalid_date-msgno
        act = refusal( value = '01.01.24' data_element = date_element )
        msg = `Eight characters are not a date unless all of them are digits` ).

  ENDMETHOD.


  METHOD given_cut_zeros_then_no.

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>value_does_not_fit-msgno
        act = refusal( value = '1000' data_element = char1_element )
        msg = `1000 would come back as 1 and must be refused` ).

  ENDMETHOD.


  METHOD given_bad_type_then_named.

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>invalid_data_element-msgno
        act = refusal( value = 'A' data_element = unknown_type )
        msg = `A type that does not exist must be named as the cause` ).

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>invalid_data_element-msgno
        act = refusal( value = 'A' data_element = structured_type )
        msg = `A type that is not elementary must be named as the cause` ).

  ENDMETHOD.


  METHOD refusal.

    TRY.
        cut->check_value( value        = value
                          data_element = data_element ).

      CATCH zcx_da_variants INTO DATA(refused).
        result = refused->if_t100_message~t100key-msgno.
    ENDTRY.

  ENDMETHOD.

ENDCLASS.
