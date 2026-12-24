*"* use this source file for your ABAP unit test classes

"! Covers {@link ZCL_DA_RULE_CHECK} on its own: no database, the real value check,
"! one rule at a time.
CLASS ltc_rule_check DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.

    DATA cut        TYPE REF TO zif_da_rule_check.
    "! Complete EQ rule, every test replaces the fields it is about.
    DATA valid_rule TYPE zif_da_variants=>ty_variant.

    CONSTANTS numeric_element TYPE zif_da_variants=>ty_data_el VALUE 'ZDE_DA_COUNTER' ##NO_TEXT.
    CONSTANTS unknown_element TYPE zif_da_variants=>ty_data_el VALUE 'ZDE_NO_SUCH'    ##NO_TEXT.

    METHODS setup.

    " ----- mandatory fields --------------------------------------------------
    "! A row without a parameter could never be read.
    METHODS given_no_parameter_then_error FOR TESTING.
    "! A row without a value has nothing to compare with.
    METHODS given_no_value_then_error     FOR TESTING.

    " ----- sign and option ---------------------------------------------------
    "! Include and exclude are the only signs.
    METHODS given_known_sign_then_ok      FOR TESTING.
    "! Any other sign, a blank and a lower case one included, is refused.
    METHODS given_unknown_sign_then_error FOR TESTING.
    "! Every operator a range table knows is accepted.
    METHODS given_known_option_then_ok    FOR TESTING.
    "! Any other operator, a blank and a lower case one included, is refused.
    METHODS given_unknown_opt_then_error  FOR TESTING.

    " ----- bounds ------------------------------------------------------------
    "! BT and NB need an upper bound.
    METHODS given_no_high_then_error      FOR TESTING.
    "! No other operator takes an upper bound.
    METHODS given_extra_high_then_error   FOR TESTING.
    "! Bounds in the wrong order would make BT answer for nothing and NB for everything.
    METHODS given_reversed_then_error     FOR TESTING.
    "! The order is that of the configured type, as text 9 would sort above 100.
    METHODS given_typed_order_then_ok     FOR TESTING.
    "! A range of one value is a range.
    METHODS given_equal_bounds_then_ok    FOR TESTING.
    "! Without a data element only the caller knows the type, and with it the order.
    METHODS given_no_element_then_ok      FOR TESTING.
    "! A bound that does not fit its type is the finding of the value check.
    METHODS given_bad_bound_then_ok       FOR TESTING.
    "! So is a data element that does not exist.
    METHODS given_bad_element_then_ok     FOR TESTING.

    "! Runs the check and returns the reason for a refusal.
    "! @parameter variant | Rule to check
    "! @parameter result  | Message number, initial when the rule was accepted
    METHODS refusal
      IMPORTING variant       TYPE zif_da_variants=>ty_variant
      RETURNING VALUE(result) TYPE symsgno.

ENDCLASS.


CLASS ltc_rule_check IMPLEMENTATION.

  METHOD setup.
    cut        = NEW zcl_da_rule_check( NEW zcl_da_value_check( ) ).
    valid_rule = VALUE #( progname    = 'TEST_PROG'
                          parameterid = 'UNIT_TEST'
                          counter     = '00001'
                          is_active   = abap_true
                          sign        = 'I'
                          opt         = 'EQ'
                          value       = '9' ).
  ENDMETHOD.


  METHOD given_no_parameter_then_error.

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>parameter_missing-msgno
        act = refusal( VALUE #( BASE valid_rule parameterid = space ) )
        msg = `A row without a parameter must be refused` ).

  ENDMETHOD.


  METHOD given_no_value_then_error.

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>value_missing-msgno
        act = refusal( VALUE #( BASE valid_rule value = space ) )
        msg = `A row without a value must be refused` ).

  ENDMETHOD.


  METHOD given_known_sign_then_ok.

    cl_abap_unit_assert=>assert_initial(
        act = refusal( VALUE #( BASE valid_rule sign = 'I' ) )
        msg = `Include is a sign` ).

    cl_abap_unit_assert=>assert_initial(
        act = refusal( VALUE #( BASE valid_rule sign = 'E' ) )
        msg = `Exclude is a sign` ).

  ENDMETHOD.


  METHOD given_unknown_sign_then_error.

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>unknown_sign-msgno
        act = refusal( VALUE #( BASE valid_rule sign = 'X' ) )
        msg = `X would be taken for include` ).

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>unknown_sign-msgno
        act = refusal( VALUE #( BASE valid_rule sign = 'e' ) )
        msg = `A lower case e would be taken for include` ).

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>unknown_sign-msgno
        act = refusal( VALUE #( BASE valid_rule sign = space ) )
        msg = `A blank sign must be refused` ).

  ENDMETHOD.


  METHOD given_known_option_then_ok.

    DATA options TYPE STANDARD TABLE OF zif_da_variants=>ty_opt WITH EMPTY KEY.

    options = VALUE #( ( 'EQ' ) ( 'NE' ) ( 'CP' ) ( 'NP' ) ( 'LT' ) ( 'LE' ) ( 'GT' ) ( 'GE' ) ).

    LOOP AT options INTO DATA(option).
      cl_abap_unit_assert=>assert_initial(
          act = refusal( VALUE #( BASE valid_rule opt = option ) )
          msg = |{ option } is an operator with one bound| ).
    ENDLOOP.

    options = VALUE #( ( 'BT' ) ( 'NB' ) ).

    LOOP AT options INTO option.
      cl_abap_unit_assert=>assert_initial(
          act = refusal( VALUE #( BASE valid_rule opt = option high_value = '99' ) )
          msg = |{ option } is an operator with two bounds| ).
    ENDLOOP.

  ENDMETHOD.


  METHOD given_unknown_opt_then_error.

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>unknown_option-msgno
        act = refusal( VALUE #( BASE valid_rule opt = 'XX' ) )
        msg = `An operator nobody evaluates must be refused` ).

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>unknown_option-msgno
        act = refusal( VALUE #( BASE valid_rule opt = 'eq' ) )
        msg = `A lower case eq would never answer` ).

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>unknown_option-msgno
        act = refusal( VALUE #( BASE valid_rule opt = space ) )
        msg = `A blank operator must be refused` ).

  ENDMETHOD.


  METHOD given_no_high_then_error.

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>high_value_missing-msgno
        act = refusal( VALUE #( BASE valid_rule opt = 'BT' ) )
        msg = `BT without an upper bound must be refused` ).

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>high_value_missing-msgno
        act = refusal( VALUE #( BASE valid_rule opt = 'NB' ) )
        msg = `NB without an upper bound must be refused` ).

  ENDMETHOD.


  METHOD given_extra_high_then_error.

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>high_value_not_allowed-msgno
        act = refusal( VALUE #( BASE valid_rule opt = 'GE' high_value = '100' ) )
        msg = `An upper bound that nobody reads must be refused` ).

  ENDMETHOD.


  METHOD given_reversed_then_error.

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>bounds_reversed-msgno
        act = refusal( VALUE #( BASE valid_rule
                                opt          = 'BT'
                                value        = '100'
                                high_value   = '9'
                                data_element = numeric_element ) )
        msg = `BT 100 AND 9 would answer for nothing` ).

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>bounds_reversed-msgno
        act = refusal( VALUE #( BASE valid_rule
                                opt          = 'NB'
                                value        = '100'
                                high_value   = '9'
                                data_element = numeric_element ) )
        msg = `NB 100 AND 9 would answer for everything` ).

  ENDMETHOD.


  METHOD given_typed_order_then_ok.

    cl_abap_unit_assert=>assert_initial(
        act = refusal( VALUE #( BASE valid_rule
                                opt          = 'BT'
                                value        = '9'
                                high_value   = '100'
                                data_element = numeric_element ) )
        msg = `9 is below 100 in a numeric type, whatever the text says` ).

  ENDMETHOD.


  METHOD given_equal_bounds_then_ok.

    cl_abap_unit_assert=>assert_initial(
        act = refusal( VALUE #( BASE valid_rule
                                opt          = 'BT'
                                value        = '9'
                                high_value   = '9'
                                data_element = numeric_element ) )
        msg = `A range of one value is a range` ).

  ENDMETHOD.


  METHOD given_no_element_then_ok.

    cl_abap_unit_assert=>assert_initial(
        act = refusal( VALUE #( BASE valid_rule opt = 'BT' value = '9' high_value = '100' ) )
        msg = `Read into a numeric range these bounds are in order` ).

  ENDMETHOD.


  METHOD given_bad_bound_then_ok.

    cl_abap_unit_assert=>assert_initial(
        act = refusal( VALUE #( BASE valid_rule
                                opt          = 'BT'
                                value        = '9'
                                high_value   = 'ABC'
                                data_element = numeric_element ) )
        msg = `The order of a bound that is no number must not be judged` ).

  ENDMETHOD.


  METHOD given_bad_element_then_ok.

    cl_abap_unit_assert=>assert_initial(
        act = refusal( VALUE #( BASE valid_rule
                                opt          = 'BT'
                                value        = '9'
                                high_value   = '100'
                                data_element = unknown_element ) )
        msg = `The order in a type that does not exist must not be judged` ).

  ENDMETHOD.


  METHOD refusal.

    TRY.
        cut->check( variant ).

      CATCH zcx_da_variants INTO DATA(refused).
        result = refused->if_t100_message~t100key-msgno.
    ENDTRY.

  ENDMETHOD.

ENDCLASS.
