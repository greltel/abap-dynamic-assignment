// not restricted: the DCL of ZR_DA_VARIANTS applies to direct access to that view only, so this
// value help lists the programs of all rows, see Authorization in the README
@AccessControl.authorizationCheck: #NOT_REQUIRED

@EndUserText.label: 'Value Help for Program Name'

@Metadata.ignorePropagatedAnnotations: true

@ObjectModel.usageType: { serviceQuality: #C, sizeCategory: #S, dataClass: #CUSTOMIZING }

@Search.searchable: true

define view entity ZI_DA_PROGNAME_VH
  as select from ZR_DA_VARIANTS
{
      @EndUserText.label: 'Program Name'
      @Search.defaultSearchElement: true
  key Progname
}
group by
  Progname
