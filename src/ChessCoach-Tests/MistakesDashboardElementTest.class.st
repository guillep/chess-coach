Class {
	#name : 'MistakesDashboardElementTest',
	#superclass : 'MMSpaceTestCase',
	#category : 'ChessCoach-Tests',
	#package : 'ChessCoach-Tests'
}

{ #category : 'helpers' }
MistakesDashboardElementTest >> database [

	| record |
	record := [ :gameId :phase :tags |
		          MistakeRecord new
			          gameId: gameId;
			          ply: 21;
			          date: (Date year: 2026 month: 10 day: 1);
			          phase: phase;
			          playedMove: 'e2e4';
			          bestMove: 'd2d4';
			          winDrop: 25;
			          explanation: 'too fast';
			          labels: (tags collect: [ :each |
							           (MistakeLabel tagId: each confidence: 1)
								           confirm;
								           yourself ]);
			          yourself ].
	^ MistakeDatabase withRecords: {
			  (record
				   value: 'g1'
				   value: 'opening'
				   value: #( 'no-blunder-check' 'hope-chess' )).
			  (record
				   value: 'g2'
				   value: 'endgame'
				   value: #( 'no-blunder-check' )) }
]

{ #category : 'tests' }
MistakesDashboardElementTest >> testCategoryBarIsShared [
	"The stacked bar of the Stats page, also used by the coach's summary: one segment per category with mistakes, in the categories' order"

	| bar |
	bar := ChessCoachWidgets
		       categoryBar: (Dictionary new
				        at: 'perception' put: 2;
				        at: 'decision' put: 1;
				        yourself)
		       scale: 4
		       width: 400.
	self assert: bar children size equals: 2.
	self
		assert:
			(bar children collect: [ :each | each background paint color ])
				asArray
		equals: {
				(ChessCoachWidgets colorOfCategory: 'perception').
				(ChessCoachWidgets colorOfCategory: 'decision') }
]

{ #category : 'tests' }
MistakesDashboardElementTest >> testEmptyState [

	| dashboard started |
	dashboard := MistakesDashboardElement new.
	started := false.
	dashboard whenStartRequestedDo: [ started := true ].
	self assert: (dashboard texts includes: 'Nothing to talk about yet').
	self uiDo: [ space root addChild: dashboard ] in: space.
	dashboard content children last eventSimulator click.
	space settle.
	self assert: started
]

{ #category : 'tests' }
MistakesDashboardElementTest >> testShowsFrequenciesPhasesTrendAndDetail [

	| dashboard selected |
	dashboard := MistakesDashboardElement new.
	dashboard database: self database.
	dashboard whenRecordSelectedDo: [ :record | selected := record ].
	self assert: (dashboard texts includes: 'No blunder check').
	self assert: (dashboard texts includes: 'Opening').
	self assert: (dashboard texts includes: 'Endgame').
	self assert: (dashboard texts includes: 'Perception').
	dashboard selectTag: 'hope-chess'.
	self assert: (dashboard texts includes: '2026-10-01 · game g1, move 11: too fast').
	self
		uiDo: [
				space extent: 1200 @ 1600.
				space root addChild: dashboard ]
		in: space.
	3 timesRepeat: [ space settle ].
	dashboard detail children last eventSimulator click.
	space settle.
	self assert: selected gameId equals: 'g1'
]
