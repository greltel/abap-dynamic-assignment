"! <p class="shorttext synchronized" lang="EN">Completeness check of one variant rule</p>
"! Rejects a row that would be stored but could never answer: a blank value, a sign or an
"! operator nobody evaluates, or bounds that do not belong to the operator.
"! <p>The API and the Fiori application ask the same implementation, so both doors into
"! the configuration table accept the same rows.</p>
INTERFACE zif_da_rule_check
  PUBLIC.

  "! Rejects a rule that is incomplete or could never be evaluated as written.
  "! <p>Whether the values fit their data element is not checked here, that is the job of
  "! {@link ZIF_DA_VALUE_CHECK}.</p>
  "! @parameter variant         | Row to check, defaults for sign and option already filled
  "! @raising   zcx_da_variants | The first thing wrong with the rule, named by its message
  METHODS check
    IMPORTING variant TYPE zif_da_variants=>ty_variant
    RAISING   zcx_da_variants.

ENDINTERFACE.
