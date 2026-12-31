# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/).

## [Unreleased]

## [3.1.0] — 2026-12-31

No consumer has to be changed to compile. Check the callers of `map_value`: an input
its data element cannot hold unchanged now raises `ZCX_DA_VARIANTS`. The new checks
run when a rule is written, rows stored by 3.0.0 stay as they are.

### Added
- `ZIF_DA_RULE_CHECK` with `ZCL_DA_RULE_CHECK`: one completeness check for the
  API and the Fiori application, injected like every other collaborator.
- Messages 025 `unknown_sign`, 026 `unknown_option` and 027 `bounds_reversed`.
- 69 unit tests (213 in total): every operator below, at and above its bounds,
  the limits of dates and times, lost counter races, the content of the
  mapping table, the draft route of the Fiori application.

### Changed
- `ZTDA_VARIANTS` is buffered generically by client, program and parameter.
  Reading a parameter again is served from the table buffer; numbering and
  replacing keep reading the database. Other application servers see a change
  after the next buffer synchronisation.
- The behavior pool refuses a blank `Value` on save, as the API already did.
  The mandatory flag only marks the field on the user interface.
- The README and the comments in the CDS views state what `ZDA_VAR` covers. It
  protects changes in the Fiori application; the list and the value helps show
  every row to every user, and create is not restricted by program. Both claimed
  otherwise before.

### Fixed
- `map_value` truncated, filtered or rounded an input its data element could
  not hold and then matched the rule for the rest of it: `INVALID` found the
  rule for `I`, `ABC` a rule for small numbers. Such an input is now refused.
- `map_value` lost the input, and with it the match, when the caller passed the
  same variable for `input` and `mapping_value`.
- `CP` and `NP` compared the input together with the blanks that pad its field.
  The ABAP keyword documentation counts them as part of the left operand, so a
  pattern that does not end with `*`, such as `*_RET`, could miss `CUST_RET`.
- Neither the API nor the behavior pool checked the sign and the operator. An
  unknown one, a lower case one included, was stored; `map_value` skipped the
  rule or took it for an include, and a `SELECT` with the range ended in the
  runtime error `SAPSQL_IN_ITAB_ILLEGAL_OPTION` or `..._ILLEGAL_SIGN`.
- `BT` and `NB` with the lower bound above the upper bound were stored and
  answered for nothing or for everything.
- The type check accepted decimals an integer or decimal type rounds away, text
  in a byte type, and a date or time behind a leading blank.

## [3.0.0] — 2026-09-19

Breaking release. See *Upgrading from 2.x* in the README before upgrading.

### Added
- GitHub Actions workflow running abaplint on every push and pull request,
  with an extended Clean ABAP rule set.
- `CONTRIBUTING.md`, issue and pull request templates, `.editorconfig`,
  `.gitattributes`.
- `ZIF_DA_REPOSITORY`, `ZIF_DA_VALUE_CHECK`, `ZIF_DA_RULE_MATCHER`,
  `ZIF_DA_SYSTEM_CONTEXT` and `ZIF_DA_AUTHORIZATION`, each with a production
  implementation, injected through the constructor of `ZCL_DA_VARIANTS` or the
  local factory of the behavior pool.
- Message class `ZDA`; `ZCX_DA_VARIANTS` names every message as a constant and
  implements `IF_ABAP_BEHV_MESSAGE`, so the same object serves API and RAP.
- `use etag` on the projection behavior definition.
- 23 new unit tests (146 in total): authorizations, stamping, exception
  contract, repository, rule matcher, constructor.

### Changed
- **Objects renamed** to the project naming convention: `ZDA_VARIANTS` →
  `ZTDA_VARIANTS`, `ZDA_VARIANTS_D` → `ZTDA_VARIANTS_D`, `ZI_DA_VARIANTS` →
  `ZR_DA_VARIANTS` (view entity, behavior definition, access control),
  `ZBP_I_DA_VARIANTS` → `ZBP_R_DA_VARIANTS`. Existing configuration rows must
  be copied to the new table.
- Delivery class of the configuration table is now `C` (customizing).
- `zcl_da_variants` split into a repository, a value checker and a rule
  matcher; the public API behind `ZIF_DA_VARIANTS` is unchanged.
  `check_value` and `data_element_exists` moved to `ZIF_DA_VALUE_CHECK`.
- Installation no longer requires editing `default_packages`: the shipped
  table needs no package list, an injected table takes the caller's list.
- The numbering handler reads the stored counters through the repository in
  one round trip instead of one `SELECT` per entity.
- `matches` renamed to avoid shadowing the built-in function.

### Fixed
- RAP unit tests no longer depend on the PFCG authorizations, the user or the
  clock of the system they run on.
- Obsolete `IS REQUESTED` replaced by `IS SUPPLIED`.
- An unknown data element was reported twice in the Fiori application.
- The instance authorization handler ignored `requested_authorizations`.
- Two sided mapping assertions in the tests were split so that a failure
  names the concept that broke.

## [2.1.0] — 2026-08-10

### Added
- `map_value`: classifies one value against the configured rules, comparing
  in the configured DDIC type, with exclude semantics and first-rule-wins
  ordering.
- `delete_variant`: idempotent removal of one row or a whole parameter,
  returning the number of rows removed.
- `check_value` as a public class method, shared by the API and the RAP
  validation `checkValueTypes`, rejecting values their data element could not
  hold unchanged (`CHAR` truncation, `NUMC` filtering, impossible dates and
  times).
- Unit tests for both RAP value help query providers, including a regression
  test for the paging contract.
- README sections for `map_value`, `delete_variant`, What's New and Known
  Limitations.

### Fixed
- Six defects found while extending the test suite, covered by `ltc_defects`.
- Message truncation in the Fiori application: RAP message texts longer than
  the message variable were cut silently.
- Early numbering could wrap the counter to `00000` when the key range was
  exhausted; it is now reported as an error.
- Values with trailing blanks in `CHAR30` fields were compared incorrectly.

## [2.0.0] — 2026-08-05

### Added
- `ZIF_DA_VARIANTS` interface in front of `ZCL_DA_VARIANTS`, with enumerated
  types for sign and option.
- `set_variant`: programmatic creation and replacement of variants with the
  same validations the Fiori application applies.
- Authorization object `ZDA_VAR` (fields `ACTVT`, `ZDA_PROG`), authorization
  class `ZDA`, DCL role on the root view entity, global and instance
  authorization handlers in the behavior pool.
- RAP validations `checkDataElements` and `checkRangeConsistency`,
  determination `setDefaults`, early numbering of the counter.
- Own domains and data elements (`ZDO_DA_*`, `ZDE_DA_*`) for every column of
  the configuration table.
- Value help query providers `ZCL_DA_SIGN_VH` and `ZCL_DA_OPTION_VH` reading
  domain fixed values; `ZCX_DA_QUERY`.
- Unit tests for the behavior pool.

### Changed
- `ZCL_DA_VARIANTS` rewritten with modern syntax, class-based error handling
  and RTTS based type conversion.
- Lock master uses `LastChangedAt` as total etag.

### Removed
- `ZI_DA_DATAELEMENT_VH`.

## [1.0.0] — 2026-03-16

### Added
- Runtime parameter framework replacing hardcoded values and `TVARVC`:
  configuration table `ZDA_VARIANTS`, `ZCL_DA_VARIANTS` with `get_variant`
  building single values, ranges and mapping tables at runtime.
- RAP managed, draft-enabled Fiori Elements application (`ZI_DA_VARIANTS`,
  `ZC_DA_VARIANTS`, `ZUI_DA_VARIANTS`, `ZUI_DA_VARIANTS_O4`).
- ABAP Unit tests on the OSQL Test Double Framework.
- abaplint configuration for ABAP for Cloud Development.

[Unreleased]: https://github.com/greltel/abap-dynamic-assignment/compare/v3.1.0...HEAD
[3.1.0]: https://github.com/greltel/abap-dynamic-assignment/compare/v3.0.0...v3.1.0
[3.0.0]: https://github.com/greltel/abap-dynamic-assignment/compare/v2.1.0...v3.0.0
[2.1.0]: https://github.com/greltel/abap-dynamic-assignment/compare/v2.0.0...v2.1.0
[2.0.0]: https://github.com/greltel/abap-dynamic-assignment/compare/v1.0.0...v2.0.0
[1.0.0]: https://github.com/greltel/abap-dynamic-assignment/releases/tag/v1.0.0
