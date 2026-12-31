// not restricted: the DCL of ZR_DA_VARIANTS applies to direct access to that view only, so this
// projection returns every row to every user of the application, see Authorization in the README
@AccessControl.authorizationCheck: #NOT_REQUIRED

@EndUserText.label: 'Projection View for Variants'

@Metadata.allowExtensions: true

@Search.searchable: true

@ObjectModel.semanticKey: [ 'Progname', 'Parameterid', 'Counter' ]

define root view entity ZC_DA_VARIANTS
  provider contract transactional_query
  as projection on ZR_DA_VARIANTS

{
      @Consumption.valueHelpDefinition: [ { entity: { name: 'ZI_DA_PROGNAME_VH', element: 'Progname' } } ]
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
  key Progname,

      @Consumption.valueHelpDefinition: [ { entity: { name: 'ZI_DA_PARAMID_VH', element: 'Parameterid' },
                                            additionalBinding: [ { localElement: 'Progname',
                                                                   element: 'Progname',
                                                                   usage: #FILTER_AND_RESULT } ] } ]
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
  key Parameterid,

  key Counter,

      IsActive,

      @Consumption.valueHelpDefinition: [ { entity: { name: 'ZI_DA_SIGN_VH', element: 'sign' } } ]
      Sign,

      @Consumption.valueHelpDefinition: [ { entity: { name: 'ZI_DA_OPTION_VH', element: 'options' } } ]
      Opt,

      Value,
      HighValue,
      DataElement,
      MappingValue,
      MappingDataElement,

      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.7
      Description,

      CreatedBy,
      CreatedAt,
      LastChangedBy,
      LastChangedAt,
      LocalLastChangedAt
}
