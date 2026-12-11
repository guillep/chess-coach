Class {
	#name : 'HomeElementTest',
	#superclass : 'MMSpaceTestCase',
	#instVars : [
		'root',
		'api',
		'session',
		'home'
	],
	#category : 'ChessCoach-Tests',
	#package : 'ChessCoach-Tests'
}

{ #category : 'support' }
HomeElementTest >> buttonsIn: anElement [
	"The buttons below anElement with their text, in order"

	| found |
	found := OrderedCollection new.
	anElement allChildrenBreadthFirstDo: [ :each |
		(each isKindOf: ToButton) ifTrue: [ found add: each ] ].
	^ found
]

{ #category : 'support' }
HomeElementTest >> click: aPrefix [
	"Click the first button whose text starts so. The event simulator settles the space itself, so it runs from the test process, never inside uiDo:"

	((self buttonsIn: home) detect: [ :each | (self textOf: each) beginsWith: aPrefix ]) eventSimulator click.
	self pulse
]

{ #category : 'support' }
HomeElementTest >> pulse [

	3 timesRepeat: [ space settle ]
]

{ #category : 'running' }
HomeElementTest >> setUp [

	super setUp.
	root := FileSystem memory root.
	api := LichessAPIClientStub withGames: 25.
	session := api newSessionOn: root.
	session login.
	session loadMoreGames.
	home := HomeElement new.
	self uiDo: [
			space extent: 1000 @ 800.
			space root addChild: home.
			home session: session ].
	self pulse
]

{ #category : 'tests' }
HomeElementTest >> testASkippedMomentDoesNotKeepAReviewOpen [

	| moment |
	moment := '{"ply":10,"color":"black","kinds":["inaccuracy","dismissed"],"pending":[],"answers":[],"candidates":{},"labels":[]}'.
	self assert: (CoachMomentReview fromDictionary: (STONJSON fromString: moment)) isDismissed.
	root / 'games' / 'g25.review-1.json' writeStreamDo: [ :stream |
		stream nextPutAll: '{"marking":false,"moments":[' , moment , ']}' ].
	self assert: (session reviewStates at: 'g25') equals: 'reviewed'
]

{ #category : 'tests' }
HomeElementTest >> testCancelDiscardsChanges [

	self click: 'Customize'.
	self click: '+ Your numbers'.
	self click: 'Remove'.
	self click: 'Cancel'.
	self assert: home cards size equals: 4.
	self deny: (root / 'home.json') exists
]

{ #category : 'tests' }
HomeElementTest >> testColumnsScaleAndRowsKeepTheirHeight [

	| before |
	before := home cards first extent.
	self uiDo: [ space extent: 2000 @ 1600 ].
	self pulse.
	self assert: home cards first extent x > before x.
	self assert: home cards first extent y equals: before y.
	self assert: self widgets first cell extent equals: 6 @ 3
]

{ #category : 'tests' }
HomeElementTest >> testConfigureCyclesAnOptionLive [

	self uiDo: [ session homeConfiguration grid place: self widgets first at: (0 @ 0 extent: 12 @ 14) ].
	self click: 'Customize'.
	self click: 'Configure'.
	self click: 'Result: any'.
	self assert: (self widgets first filter at: 'result') equals: 'won'.
	self click: 'Result: won'.
	self assert: (self widgets first filter at: 'result') equals: 'lost'
]

{ #category : 'tests' }
HomeElementTest >> testDefaultHomeShowsItsFourCards [

	self assert: home cards size equals: 4
]

{ #category : 'tests' }
HomeElementTest >> testDraggingABarMovesTheCard [

	| widget bar |
	self click: 'Customize'.
	widget := self widgets last.
	bar := home cards last childWithId: #bar.
	bar eventSimulator dragBy: 0 @ -300.
	self pulse.
	self assert: widget cell top < 7
]

{ #category : 'tests' }
HomeElementTest >> testDraggingTheCornerResizesTheCard [

	| widget corner |
	self click: 'Customize'.
	widget := self widgets last.
	corner := home cards last childWithId: #corner.
	corner eventSimulator dragBy: -300 @ -120.
	self pulse.
	self assert: widget cell width < 6.
	self assert: widget cell height < 9
]

{ #category : 'tests' }
HomeElementTest >> testDroppingAndResizingSnapToCells [

	| widget |
	widget := self widgets last.
	self uiDo: [ home drop: widget at: 3 @ -50 ].
	self assert: widget cell origin equals: 0 @ 0.
	self uiDo: [ home resize: widget to: 1 @ 1 ].
	self assert: widget cell extent equals: widget class minimumExtent
]

{ #category : 'tests' }
HomeElementTest >> testEditingAddsAndDoneSaves [

	self click: 'Customize'.
	self click: '+ Your numbers'.
	self assert: home cards size equals: 5.
	self click: 'Done'.
	self assert: (root / 'home.json') exists.
	self uiDo: [ session homeConfiguration reload ].
	self assert: self widgets size equals: 5
]

{ #category : 'tests' }
HomeElementTest >> testEditingTheTitleIsKeptOnDone [

	self click: 'Customize'.
	self click: 'Configure'.
	self uiDo: [ home titleField text: 'Mine' ].
	self click: 'Done'.
	self assert: self widgets first title equals: 'Mine'
]

{ #category : 'tests' }
HomeElementTest >> testEveryUnreviewedMomentKeepsAReviewOpen [

	| moment |
	moment := '{"ply":10,"color":"black","kinds":["inaccuracy"],"pending":[],"answers":[],"candidates":{},"labels":[]}'.
	root / 'games' / 'g25.review-1.json' writeStreamDo: [ :stream |
		stream nextPutAll: '{"marking":false,"moments":[' , moment , ']}' ].
	self assert: (session reviewStates at: 'g25') equals: 'inProgress'
]

{ #category : 'tests' }
HomeElementTest >> testFilterByColor [

	| filter |
	self uiDo: [ session lichessUsername: 'alice' ].
	filter := GameFilter new.
	filter at: 'color' put: 'white'.
	self assert: (session gamesPassing: filter) size equals: session games size.
	filter at: 'color' put: 'black'.
	self assert: (session gamesPassing: filter) isEmpty
]

{ #category : 'tests' }
HomeElementTest >> testFilterCriteria [

	| filter |
	filter := GameFilter new.
	self
		assert: (session gamesPassing: filter) size
		equals: session games size.
	filter at: 'source' put: 'nowhere'.
	self assert: (session gamesPassing: filter) isEmpty.
	filter := GameFilter new.
	filter at: 'days' put: 1.
	filter at: 'source' put: session games first source.
	self assert:
		(session gamesPassing: filter) size <= session games size.
	filter := GameFilter new.
	filter at: 'speed' put: 'none'.
	self assert: (session gamesPassing: filter) isEmpty
]

{ #category : 'tests' }
HomeElementTest >> testGameWidgetsHonourTheirCount [

	{
		HomeSuggestionsWidget.
		HomeLatestGamesWidget } do: [ :class |
			| widget |
			widget := class atCell: (0 @ 0 extent: 6 @ 4).
			widget option: 'count' put: 3.
			self assert: (widget rowsOn: home) size equals: 3 ]
]

{ #category : 'tests' }
HomeElementTest >> testGameWidgetsWithoutMatchesSayNoGamesRightNow [

	HomeSuggestionsWidget withAllSuperclasses.
	{
		HomeSuggestionsWidget.
		HomeLatestGamesWidget } do: [ :class |
			| widget rows |
			widget := class atCell: (0 @ 0 extent: 6 @ 4).
			widget filterAt: 'source' put: 'nowhere'.
			rows := widget rowsOn: home.
			self assert: rows size equals: 1.
			self assert: rows first text asString equals: 'No games right now' ]
]

{ #category : 'tests' }
HomeElementTest >> testNarrowWindowStacksWithoutChangingCells [

	| cells tops |
	cells := self widgets collect: [ :each | each cell ].
	self uiDo: [ space extent: 500 @ 800 ].
	self pulse.
	self uiDo: [ home placeCards ].
	self pulse.
	tops := home cards collect: [ :each | each position y ].
	self assert: tops asSet size equals: 4.
	self assert: (home cards allSatisfy: [ :each | each position x = 0 ]).
	self assert: (self widgets collect: [ :each | each cell ]) equals: cells
]

{ #category : 'tests' }
HomeElementTest >> testNotificationsCanBeDismissedAndShown [

	| shown |
	shown := false.
	home whenShowGamesDo: [ shown := true ].
	self uiDo: [
			session notifications post: (MMNotification
					 key: 'games'
					 kind: #newGames
					 title: '2 new games'
					 text: '').
			home update ].
	self pulse.
	self click: 'Show'.
	self assert: shown.
	((self buttonsIn: home cards third) detect: [ :each | (self textOf: each) isEmpty ]) eventSimulator click.
	self pulse.
	self assert: session notifications visible isEmpty
]

{ #category : 'tests' }
HomeElementTest >> testNotificationsHonourKindsUnreadAndCount [
	"Rows come with a separator between them"

	| widget |
	self uiDo: [
			#( #newGames #update #error ) doWithIndex: [ :kind :index |
					session notifications post: (MMNotification
							 key: 'k' , index printString
							 kind: kind
							 title: kind asString
							 text: '') ] ].
	widget := HomeNotificationsWidget atCell: (0 @ 0 extent: 6 @ 4).
	self assert: (widget rowsOn: home) size equals: 5.
	widget option: 'count' put: 2.
	self assert: (widget rowsOn: home) size equals: 3.
	widget option: 'count' put: nil.
	widget option: 'hiddenKinds' put: #( 'error' ).
	self assert: (widget rowsOn: home) size equals: 3.
	self uiDo: [ session notifications markAllRead ].
	widget option: 'unreadOnly' put: true.
	self assert: (widget rowsOn: home) first text asString equals: 'No notifications'
]

{ #category : 'tests' }
HomeElementTest >> testNumbersShowWhatWasChosen [

	| widget texts |
	self writeReviewOf: 'g25' marking: true.
	widget := HomeNumbersWidget atCell: (0 @ 0 extent: 6 @ 4).
	texts := (widget rowsOn: home) collect: [ :each | each text asString ].
	self assert: texts first equals: '20 games'.
	self assert: texts second equals: '1 reviewed'.
	self assert: texts size equals: 3.
	widget option: 'numbers' put: #( 'winrate' 'streak' 'rating' ).
	texts := (widget rowsOn: home) collect: [ :each | each text asString ].
	self assert: (texts first beginsWith: 'Winrate: ').
	self assert: (texts second beginsWith: 'Winning streak: ')
		| (texts second beginsWith: 'Rating')
]

{ #category : 'tests' }
HomeElementTest >> testRatingComesFromMyNewestGameWithOne [

	| game |
	self uiDo: [ session lichessUsername: 'alice' ].
	self assert: (session ratingAt: nil) isNil.
	game := LichessAPIClientStub gameNumber: 26.
	game at: 'pgn' put: '[White "alice"]
[Black "Stockfish"]
[WhiteElo "1500"]
[Result "1-0"]

1. e4 e5 1-0'.
	api addNewestGame: game.
	self uiDo: [ session refresh ].
	self assert: (session ratingAt: nil) equals: 1500
]

{ #category : 'tests' }
HomeElementTest >> testRemovingAConfiguredWidgetAsksFirst [

	self click: 'Customize'.
	self uiDo: [ self widgets first option: 'count' put: 2 ].
	self click: 'Remove'.
	self assert: home cards size equals: 4.
	self click: 'No'.
	self assert: home cards size equals: 4.
	self click: 'Remove'.
	self click: 'Yes'.
	self assert: home cards size equals: 3
]

{ #category : 'tests' }
HomeElementTest >> testResetAsksAndGoesBackToTheDefault [

	self click: 'Customize'.
	self click: 'Remove'.
	self assert: home cards size equals: 3.
	self click: 'Reset'.
	self click: 'Yes'.
	self assert: home cards size equals: 4
]

{ #category : 'tests' }
HomeElementTest >> testResizingADroppedCardNeverOverlaps [

	| cells |
	self click: 'Customize'.
	(home cards last childWithId: #corner) eventSimulator dragBy: -300 @ 40.
	self pulse.
	(home cards second childWithId: #corner) eventSimulator dragBy: 0 @ 120.
	self pulse.
	cells := self widgets collect: [ :each | each cell ].
	cells do: [ :a | cells do: [ :b | a == b ifFalse: [ self deny: (a intersects: b) ] ] ]
]

{ #category : 'tests' }
HomeElementTest >> testResultsPartitionTheGames [

	| counts |
	counts := #( 'won' 'lost' 'draw' ) collect: [ :result |
			          | filter |
			          filter := GameFilter new.
			          filter at: 'result' put: result.
			          (session gamesPassing: filter) size ].
	self assert: counts sum equals: session games size
]

{ #category : 'tests' }
HomeElementTest >> testReviewStates [

	| filter |
	self writeReviewOf: 'g25' marking: true.
	self writeReviewOf: 'g24' marking: false.
	self assert: (session reviewStates at: 'g25') equals: 'inProgress'.
	self assert: (session reviewStates at: 'g24') equals: 'reviewed'.
	#( 'inProgress' 'g25' 'reviewed' 'g24' ) pairsDo: [ :state :id |
			filter := GameFilter new.
			filter at: 'review' put: state.
			self
				assert:
					((session gamesPassing: filter) collect: [ :each | each gameId ])
						asArray
				equals: { id } ].
	filter := GameFilter new.
	filter at: 'review' put: 'unreviewed'.
	self assert: (session gamesPassing: filter) size equals: 18
]

{ #category : 'tests' }
HomeElementTest >> testSuggestionsPutGamesInProgressFirstAndLeaveFinishedOut [

	| games |
	self writeReviewOf: 'g20' marking: true.
	self writeReviewOf: 'g25' marking: false.
	games := session suggestedGames: GameFilter new.
	self assert: games first gameId equals: 'g20'.
	self deny: (games anySatisfy: [ :each | each gameId = 'g25' ]).
	self
		assert: (games collect: [ :each | each gameId ]) asSet size
		equals: games size
]

{ #category : 'support' }
HomeElementTest >> textOf: aButton [

	^ aButton label
		  ifNil: [ '' ]
		  ifNotNil: [ :label | label text asString ]
]

{ #category : 'support' }
HomeElementTest >> uiDo: aBlock [
	"Run aBlock in the space's UI process and wait until it settles"

	self uiDo: aBlock in: space
]

{ #category : 'support' }
HomeElementTest >> widgets [

	^ session homeConfiguration grid widgets
]

{ #category : 'support' }
HomeElementTest >> writeReviewOf: aGameId marking: aBoolean [

	root / 'games' / (aGameId , '.review-1.json') writeStreamDo: [
			:stream |
			stream nextPutAll: (STONJSON toString: (Dictionary new
						  at: 'marking' put: aBoolean;
						  at: 'moments' put: #(  );
						  yourself)) ]
]
