*"* use this source file for your ABAP unit test classes

"! Covers {@link ZCL_DA_RULE_MATCHER} on its own: no database, the real
"! value check, one rule at a time.
CLASS ltc_rule_matcher DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.

    DATA cut         TYPE REF TO zif_da_rule_matcher.
    DATA value_check TYPE REF TO zif_da_value_check.

    CONSTANTS numeric_element TYPE zif_da_variants=>ty_data_el VALUE 'ZDE_DA_COUNTER' ##NO_TEXT.
    CONSTANTS integer_element TYPE zif_da_variants=>ty_data_el VALUE 'INT4' ##NO_TEXT.
    CONSTANTS char1_element   TYPE zif_da_variants=>ty_data_el VALUE 'ZDE_DA_SIGN' ##NO_TEXT.
    CONSTANTS date_element    TYPE zif_da_variants=>ty_data_el VALUE 'DATUM' ##NO_TEXT.

    METHODS setup.

    "! EQ compares in the DDIC type, so 9 and 00009 are the same NUMC value.
    METHODS given_eq_numc_then_typed      FOR TESTING RAISING cx_static_check.
    "! GE compares numerically, so 9 stays below 100.
    METHODS given_ge_numc_then_numeric    FOR TESTING RAISING cx_static_check.
    "! CP compares on the stored strings, wildcards included.
    METHODS given_cp_then_pattern         FOR TESTING RAISING cx_static_check.
    "! NB is the complement of BT.
    METHODS given_nb_inside_then_rejected FOR TESTING RAISING cx_static_check.
    "! An unknown operator answers false instead of dumping.
    METHODS given_unknown_opt_then_false  FOR TESTING RAISING cx_static_check.
    "! An input the type cannot hold is reported, not silently compared.
    METHODS given_bad_input_then_error    FOR TESTING RAISING cx_static_check.
    "! Without an injected value check the matcher works with the production one.
    METHODS given_no_check_then_default   FOR TESTING RAISING cx_static_check.

    " ----- every operator, below, at and above its bounds --------------------
    "! EQ answers at its bound and nowhere else.
    METHODS given_eq_then_only_bound      FOR TESTING RAISING cx_static_check.
    "! NE answers everywhere but at its bound.
    METHODS given_ne_then_all_but_bound   FOR TESTING RAISING cx_static_check.
    "! LT answers below its bound, the bound itself stays out.
    METHODS given_lt_then_below           FOR TESTING RAISING cx_static_check.
    "! LE answers up to its bound, the bound included.
    METHODS given_le_then_up_to_bound     FOR TESTING RAISING cx_static_check.
    "! GT answers above its bound, the bound itself stays out.
    METHODS given_gt_then_above           FOR TESTING RAISING cx_static_check.
    "! GE answers from its bound upwards, the bound included.
    METHODS given_ge_then_from_bound      FOR TESTING RAISING cx_static_check.
    "! BT includes both of its bounds.
    METHODS given_bt_then_bounds_in       FOR TESTING RAISING cx_static_check.
    "! NB leaves both of its bounds out.
    METHODS given_nb_then_bounds_out      FOR TESTING RAISING cx_static_check.

    " ----- patterns ----------------------------------------------------------
    "! NP answers for everything its pattern does not cover.
    METHODS given_np_then_uncovered       FOR TESTING RAISING cx_static_check.
    "! The blanks that pad the input field are not part of the value a pattern sees.
    METHODS given_suffix_then_no_padding  FOR TESTING RAISING cx_static_check.

    " ----- an input its type would change in silence -------------------------
    "! CHAR truncates, so a longer input must not match the rule for its first characters.
    METHODS given_long_input_then_error   FOR TESTING.
    "! NUMC turns text into zeros, so text must not match a rule for small numbers.
    METHODS given_text_for_numc_then_err  FOR TESTING.
    "! The two sided operators must refuse such an input as well.
    METHODS given_text_for_bt_then_error  FOR TESTING.
    "! A day that does not exist must not match a rule for the days around it.
    METHODS given_bad_date_then_error     FOR TESTING.

    "! Evaluates an operator with the bound 100 for the inputs 9, 100 and 101.
    "! <p>As text 9 sorts above 100, so a comparison that is not typed shows up as well.</p>
    "! @parameter option | Operator with one bound
    "! @parameter result | One character per input, X where the rule answers
    METHODS below_at_above
      IMPORTING option        TYPE zif_da_variants=>ty_opt
      RETURNING VALUE(result) TYPE string
      RAISING   zcx_da_variants.

    "! Evaluates an operator with the bounds 9 and 100 for the inputs 8, 9, 50, 100 and 101.
    "! @parameter option | Operator with two bounds
    "! @parameter result | One character per input, X where the rule answers
    METHODS across_both_bounds
      IMPORTING option        TYPE zif_da_variants=>ty_opt
      RETURNING VALUE(result) TYPE string
      RAISING   zcx_da_variants.

    "! Evaluates one rule for several inputs.
    "! @parameter variant | Rule to evaluate
    "! @parameter inputs  | Values to classify
    "! @parameter result  | One character per input, X where the rule answers
    METHODS answers
      IMPORTING variant       TYPE zif_da_variants=>ty_variant
                inputs        TYPE string_table
      RETURNING VALUE(result) TYPE string
      RAISING   zcx_da_variants.

    "! Evaluates a rule that has to be refused and returns the reason.
    "! @parameter variant | Rule to evaluate
    "! @parameter input   | Value its type cannot hold
    "! @parameter result  | Message number, initial when the rule was evaluated after all
    METHODS refusal
      IMPORTING variant       TYPE zif_da_variants=>ty_variant
                input         TYPE zif_da_variants=>ty_value
      RETURNING VALUE(result) TYPE symsgno.

    METHODS rule
      IMPORTING option        TYPE zif_da_variants=>ty_opt
                low           TYPE zif_da_variants=>ty_value
                high          TYPE zif_da_variants=>ty_value    OPTIONAL
                data_element  TYPE zif_da_variants=>ty_data_el OPTIONAL
      RETURNING VALUE(result) TYPE zif_da_variants=>ty_variant.

    METHODS element_of
      IMPORTING variant       TYPE zif_da_variants=>ty_variant
      RETURNING VALUE(result) TYPE REF TO cl_abap_elemdescr
      RAISING   zcx_da_variants.

ENDCLASS.


CLASS ltc_rule_matcher IMPLEMENTATION.

  METHOD setup.
    value_check = NEW zcl_da_value_check( ).
    cut         = NEW zcl_da_rule_matcher( value_check ).
  ENDMETHOD.


  METHOD given_eq_numc_then_typed.

    DATA(variant) = rule( option = 'EQ' low = '9' data_element = numeric_element ).

    cl_abap_unit_assert=>assert_true(
        act = cut->accepts( variant = variant input = '00009' element = element_of( variant ) )
        msg = `EQ must compare in the DDIC type, where 9 and 00009 are equal` ).

  ENDMETHOD.


  METHOD given_ge_numc_then_numeric.

    DATA(variant) = rule( option = 'GE' low = '100' data_element = numeric_element ).

    cl_abap_unit_assert=>assert_false(
        act = cut->accepts( variant = variant input = '9' element = element_of( variant ) )
        msg = `GE must compare numerically, 9 is below 100` ).

  ENDMETHOD.


  METHOD given_cp_then_pattern.

    DATA(variant) = rule( option = 'CP' low = 'CUST*' ).

    cl_abap_unit_assert=>assert_true(
        act = cut->accepts( variant = variant input = 'CUSTOMER' element = element_of( variant ) )
        msg = `CP must match the stored pattern character wise` ).

  ENDMETHOD.


  METHOD given_nb_inside_then_rejected.

    DATA(variant) = rule( option = 'NB' low = '10' high = '20' data_element = numeric_element ).

    cl_abap_unit_assert=>assert_false(
        act = cut->accepts( variant = variant input = '15' element = element_of( variant ) )
        msg = `NB must reject a value inside the bounds` ).

  ENDMETHOD.


  METHOD given_unknown_opt_then_false.

    DATA(variant) = rule( option = 'XX' low = 'A' ).

    cl_abap_unit_assert=>assert_false(
        act = cut->accepts( variant = variant input = 'A' element = element_of( variant ) )
        msg = `An operator the matcher does not know must not accept anything` ).

  ENDMETHOD.


  METHOD given_bad_input_then_error.

    " a CHAR target would truncate in silence, an integer target refuses the text
    DATA(variant) = rule( option = 'EQ' low = '1' data_element = integer_element ).

    TRY.
        cut->accepts( variant = variant input = 'ABC' element = element_of( variant ) ).

        cl_abap_unit_assert=>fail( msg = `An input its type cannot convert must be reported` ).

      CATCH zcx_da_variants.
        " then - expected
    ENDTRY.

  ENDMETHOD.


  METHOD given_no_check_then_default.

    cut = NEW zcl_da_rule_matcher( ).

    cl_abap_unit_assert=>assert_equals(
        exp = `-X-`
        act = below_at_above( 'EQ' )
        msg = `The matcher must work without an injected value check` ).

  ENDMETHOD.


  METHOD given_eq_then_only_bound.

    cl_abap_unit_assert=>assert_equals(
        exp = `-X-`
        act = below_at_above( 'EQ' )
        msg = `EQ must answer at its bound and nowhere else` ).

  ENDMETHOD.


  METHOD given_ne_then_all_but_bound.

    cl_abap_unit_assert=>assert_equals(
        exp = `X-X`
        act = below_at_above( 'NE' )
        msg = `NE must answer everywhere but at its bound` ).

  ENDMETHOD.


  METHOD given_lt_then_below.

    cl_abap_unit_assert=>assert_equals(
        exp = `X--`
        act = below_at_above( 'LT' )
        msg = `LT must answer below its bound and not at it` ).

  ENDMETHOD.


  METHOD given_le_then_up_to_bound.

    cl_abap_unit_assert=>assert_equals(
        exp = `XX-`
        act = below_at_above( 'LE' )
        msg = `LE must answer up to and including its bound` ).

  ENDMETHOD.


  METHOD given_gt_then_above.

    cl_abap_unit_assert=>assert_equals(
        exp = `--X`
        act = below_at_above( 'GT' )
        msg = `GT must answer above its bound and not at it` ).

  ENDMETHOD.


  METHOD given_ge_then_from_bound.

    cl_abap_unit_assert=>assert_equals(
        exp = `-XX`
        act = below_at_above( 'GE' )
        msg = `GE must answer from its bound upwards, the bound included` ).

  ENDMETHOD.


  METHOD given_bt_then_bounds_in.

    cl_abap_unit_assert=>assert_equals(
        exp = `-XXX-`
        act = across_both_bounds( 'BT' )
        msg = `BT must include both of its bounds` ).

  ENDMETHOD.


  METHOD given_nb_then_bounds_out.

    cl_abap_unit_assert=>assert_equals(
        exp = `X---X`
        act = across_both_bounds( 'NB' )
        msg = `NB must leave both of its bounds out` ).

  ENDMETHOD.


  METHOD given_np_then_uncovered.

    cl_abap_unit_assert=>assert_equals(
        exp = `-X`
        act = answers( variant = rule( option = 'NP' low = 'CUST*' )
                       inputs  = VALUE #( ( `CUSTOMER` ) ( `VENDOR` ) ) )
        msg = `NP must answer for everything its pattern does not cover` ).

  ENDMETHOD.


  METHOD given_suffix_then_no_padding.

    " the input is a field of 255 characters, CUST_RET is followed by 247 blanks in it
    DATA(inputs) = VALUE string_table( ( `CUST_RET` ) ( `CUST_STD` ) ).

    cl_abap_unit_assert=>assert_equals(
        exp = `X-`
        act = answers( variant = rule( option = 'CP' low = '*_RET' )
                       inputs  = inputs )
        msg = `CP must find the end of the value, not the end of the field` ).

    cl_abap_unit_assert=>assert_equals(
        exp = `-X`
        act = answers( variant = rule( option = 'NP' low = '*_RET' )
                       inputs  = inputs )
        msg = `NP must find the end of the value, not the end of the field` ).

  ENDMETHOD.


  METHOD given_long_input_then_error.

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>value_does_not_fit-msgno
        act = refusal( variant = rule( option = 'EQ' low = 'I' data_element = char1_element )
                       input   = 'INVALID' )
        msg = `INVALID must not match the rule for I` ).

  ENDMETHOD.


  METHOD given_text_for_numc_then_err.

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>value_does_not_fit-msgno
        act = refusal( variant = rule( option = 'LE' low = '100' data_element = numeric_element )
                       input   = 'ABC' )
        msg = `Text must not match a numeric rule as if it were zero` ).

  ENDMETHOD.


  METHOD given_text_for_bt_then_error.

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>value_does_not_fit-msgno
        act = refusal( variant = rule( option = 'BT' low = '0' high = '100' data_element = numeric_element )
                       input   = 'ABC' )
        msg = `Text must not fall into a numeric range as if it were zero` ).

  ENDMETHOD.


  METHOD given_bad_date_then_error.

    cl_abap_unit_assert=>assert_equals(
        exp = zcx_da_variants=>invalid_date-msgno
        act = refusal( variant = rule( option = 'GE' low = '20240101' data_element = date_element )
                       input   = '20241399' )
        msg = `A day that does not exist must not match a date rule` ).

  ENDMETHOD.


  METHOD below_at_above.

    result = answers( variant = rule( option = option low = '100' data_element = numeric_element )
                      inputs  = VALUE #( ( `9` ) ( `100` ) ( `101` ) ) ).

  ENDMETHOD.


  METHOD across_both_bounds.

    result = answers( variant = rule( option = option low = '9' high = '100' data_element = numeric_element )
                      inputs  = VALUE #( ( `8` ) ( `9` ) ( `50` ) ( `100` ) ( `101` ) ) ).

  ENDMETHOD.


  METHOD answers.

    DATA(element) = element_of( variant ).

    LOOP AT inputs INTO DATA(input).
      result = result && COND string( WHEN cut->accepts( variant = variant
                                                         input   = CONV #( input )
                                                         element = element ) = abap_true
                                      THEN `X`
                                      ELSE `-` ).
    ENDLOOP.

  ENDMETHOD.


  METHOD refusal.

    TRY.
        cut->accepts( variant = variant
                      input   = input
                      element = element_of( variant ) ).

      CATCH zcx_da_variants INTO DATA(refused).
        result = refused->if_t100_message~t100key-msgno.
    ENDTRY.

  ENDMETHOD.


  METHOD rule.

    result = VALUE #( progname     = 'TEST_PROG'
                      parameterid  = 'UNIT_TEST'
                      counter      = '00001'
                      is_active    = abap_true
                      sign         = 'I'
                      opt          = option
                      value        = low
                      high_value   = high
                      data_element = data_element ).

  ENDMETHOD.


  METHOD element_of.

    result = value_check->resolve_element_type( data_element = variant-data_element
                                                sample_value = variant-value ).

  ENDMETHOD.

ENDCLASS.
