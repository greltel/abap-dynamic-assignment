"! <p class="shorttext synchronized" lang="EN">Completeness check of one variant rule</p>
"! Production implementation of {@link ZIF_DA_RULE_CHECK}. Compares the bounds through
"! {@link ZIF_DA_VALUE_CHECK}, that is in the configured type.
CLASS zcl_da_rule_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zif_da_rule_check.

    "! Creates the check on the given value check.
    "! @parameter value_check | Converter for the bounds
    METHODS constructor
      IMPORTING value_check TYPE REF TO zif_da_value_check.

  PRIVATE SECTION.

    DATA value_check TYPE REF TO zif_da_value_check.

    "! Rejects a row without a parameter or without a value.
    "! @parameter variant         | Row to check
    "! @raising   zcx_da_variants | Parameter or value is initial
    METHODS check_mandatory
      IMPORTING variant TYPE zif_da_variants=>ty_variant
      RAISING   zcx_da_variants.

    "! Rejects a sign that is neither include nor exclude.
    "! @parameter sign            | Sign of the rule
    "! @raising   zcx_da_variants | The sign is unknown
    METHODS check_sign
      IMPORTING sign TYPE zif_da_variants=>ty_sign
      RAISING   zcx_da_variants.

    "! Rejects an operator that no range table and no rule evaluation knows.
    "! @parameter option          | Comparison operator of the rule
    "! @raising   zcx_da_variants | The operator is unknown
    METHODS check_option
      IMPORTING option TYPE zif_da_variants=>ty_opt
      RAISING   zcx_da_variants.

    "! Rejects an upper bound that is missing, or given where none belongs.
    "! @parameter variant         | Row to check
    "! @raising   zcx_da_variants | The upper bound does not match the operator
    METHODS check_high_value
      IMPORTING variant TYPE zif_da_variants=>ty_variant
      RAISING   zcx_da_variants.

    "! Rejects bounds in the wrong order, compared in the configured type.
    "! <p>Without a data element the type of the bounds is the one the caller reads them
    "! into, and only the caller knows their order.</p>
    "! @parameter variant         | Row to check, must carry both bounds
    "! @raising   zcx_da_variants | The lower bound is greater than the upper bound
    METHODS check_bound_order
      IMPORTING variant TYPE zif_da_variants=>ty_variant
      RAISING   zcx_da_variants.

    "! Converts one bound into the configured type.
    "! @parameter value           | Bound as it is stored
    "! @parameter data_element    | Data element of both bounds
    "! @parameter result          | Data reference holding the converted bound
    "! @raising   zcx_da_variants | The type does not exist or cannot hold the bound
    METHODS typed_bound
      IMPORTING value         TYPE zif_da_variants=>ty_value
                data_element  TYPE zif_da_variants=>ty_data_el
      RETURNING VALUE(result) TYPE REF TO data
      RAISING   zcx_da_variants.

    "! Answers whether the operator works on two bounds.
    "! @parameter option | Comparison operator
    "! @parameter result | <em>abap_true</em> for BT and NB
    METHODS takes_two_bounds
      IMPORTING option        TYPE zif_da_variants=>ty_opt
      RETURNING VALUE(result) TYPE abap_boolean.

ENDCLASS.



CLASS zcl_da_rule_check IMPLEMENTATION.


  METHOD constructor.

    me->value_check = value_check.

  ENDMETHOD.


  METHOD zif_da_rule_check~check.

    check_mandatory( variant ).
    check_sign( variant-sign ).
    check_option( variant-opt ).
    check_high_value( variant ).

    IF takes_two_bounds( variant-opt ) = abap_true AND variant-data_element IS NOT INITIAL.
      check_bound_order( variant ).
    ENDIF.

  ENDMETHOD.


  METHOD check_mandatory.

    IF variant-parameterid IS INITIAL.
      RAISE EXCEPTION NEW zcx_da_variants( textid = zcx_da_variants=>parameter_missing ).
    ENDIF.

    IF variant-value IS INITIAL.
      RAISE EXCEPTION NEW zcx_da_variants( textid = zcx_da_variants=>value_missing
                                           msgv1  = variant-parameterid ).
    ENDIF.

  ENDMETHOD.


  METHOD check_sign.

    IF sign <> zif_da_variants=>sign_include AND sign <> zif_da_variants=>sign_exclude.
      RAISE EXCEPTION NEW zcx_da_variants( textid = zcx_da_variants=>unknown_sign
                                           msgv1  = sign ).
    ENDIF.

  ENDMETHOD.


  METHOD check_option.

    " an unknown operator would be skipped by map_value( ) and dump in the SELECT that gets the range
    CASE option.
      WHEN zif_da_variants=>opt_eq OR zif_da_variants=>opt_ne
        OR zif_da_variants=>opt_bt OR zif_da_variants=>opt_nb
        OR zif_da_variants=>opt_cp OR zif_da_variants=>opt_np
        OR zif_da_variants=>opt_lt OR zif_da_variants=>opt_le
        OR zif_da_variants=>opt_gt OR zif_da_variants=>opt_ge.
        RETURN.

      WHEN OTHERS.
        RAISE EXCEPTION NEW zcx_da_variants( textid = zcx_da_variants=>unknown_option
                                             msgv1  = option ).
    ENDCASE.

  ENDMETHOD.


  METHOD check_high_value.

    DATA(takes_high_value) = takes_two_bounds( variant-opt ).

    IF takes_high_value = abap_true AND variant-high_value IS INITIAL.
      RAISE EXCEPTION NEW zcx_da_variants( textid = zcx_da_variants=>high_value_missing
                                           msgv1  = variant-opt ).
    ENDIF.

    IF takes_high_value = abap_false AND variant-high_value IS NOT INITIAL.
      RAISE EXCEPTION NEW zcx_da_variants( textid = zcx_da_variants=>high_value_not_allowed
                                           msgv1  = variant-opt ).
    ENDIF.

  ENDMETHOD.


  METHOD check_bound_order.

    TRY.
        DATA(typed_low)  = typed_bound( value        = variant-value
                                        data_element = variant-data_element ).

        DATA(typed_high) = typed_bound( value        = variant-high_value
                                        data_element = variant-data_element ).

      CATCH zcx_da_variants.
        " a bound its type cannot hold is reported by the value check, its order says nothing
        RETURN.
    ENDTRY.

    ASSIGN typed_low->*  TO FIELD-SYMBOL(<low>).
    ASSIGN typed_high->* TO FIELD-SYMBOL(<high>).

    IF <low> > <high>.
      RAISE EXCEPTION NEW zcx_da_variants( textid = zcx_da_variants=>bounds_reversed
                                           msgv1  = variant-opt ).
    ENDIF.

  ENDMETHOD.


  METHOD typed_bound.

    value_check->check_value( value        = value
                              data_element = data_element ).

    DATA(element) = value_check->resolve_element_type( data_element = data_element
                                                       sample_value = value ).

    result = value_check->convert( value        = value
                                   data_element = data_element
                                   element      = element ).

  ENDMETHOD.


  METHOD takes_two_bounds.

    result = xsdbool( option = zif_da_variants=>opt_bt OR option = zif_da_variants=>opt_nb ).

  ENDMETHOD.


ENDCLASS.
