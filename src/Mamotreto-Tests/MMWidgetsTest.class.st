"
I check the widgets `MMWidgets` builds, in an open space.
"
Class {
	#name : 'MMWidgetsTest',
	#superclass : 'MMSpaceTestCase',
	#category : 'Mamotreto-Tests',
	#package : 'Mamotreto-Tests'
}

{ #category : 'tests' }
MMWidgetsTest >> testDropdownWithAPlaceholderIsOneSelect [

	| select |
	select := MMWidgets dropdown: { ('One' -> 1) } placeholder: 'Add one' do: [ :value |  ].
	self uiDo: [ space root addChild: select ] in: space.
	self assert: (space root allChildrenBreadthFirstSelect: [ :each | each isKindOf: ToSingleSelectElement ]) size equals: 1
]

{ #category : 'tests' }
MMWidgetsTest >> testDropdownWithAPlaceholderPassesEachPick [

	| picked select |
	picked := OrderedCollection new.
	select := MMWidgets
		          dropdown: {
				          ('One' -> 1).
				          ('Two' -> 2) }
		          placeholder: 'Add one'
		          do: [ :value | picked add: value ].
	self uiDo: [ space root addChild: select ] in: space.
	self assert: select selectedDataItem isNil.
	self uiDo: [ select selecter selectIndex: 2 ] in: space.
	self assert: picked asArray equals: #( 2 )
]
