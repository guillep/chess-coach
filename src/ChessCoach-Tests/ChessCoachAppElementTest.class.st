Class {
	#name : 'ChessCoachAppElementTest',
	#superclass : 'MMSpaceTestCase',
	#instVars : [
		'api',
		'session',
		'app',
		'scripter'
	],
	#category : 'ChessCoach-Tests',
	#package : 'ChessCoach-Tests'
}

{ #category : 'support' }
ChessCoachAppElementTest >> choose: aButton [
	"Click a toggle whose text changes once chosen, so it can't be looked up again"

	BlSpace simulateClickOn: aButton.
	scripter settle
]

{ #category : 'support' }
ChessCoachAppElementTest >> choose: aString in: aSelect [
	"Press on the dropdown, which opens it, release, and click the option showing aString"

	| option |
	BlSpace simulateMouseDownOn: aSelect.
	3 timesRepeat: [
			scripter settle.
			(Delay forMilliseconds: 50) wait ].
	BlSpace simulateMouseUpOn: aSelect.
	scripter settle.
	option := nil.
	aSelect popupListElement allChildrenBreadthFirstDo: [ :each |
		(each isKindOf: ToLabel) ifTrue: [ each text asString = aString ifTrue: [ option := each ] ] ].
	self assert: option notNil description: 'option listed'.
	BlSpace simulateClickOn: option.
	scripter settle
]

{ #category : 'helpers' }
ChessCoachAppElementTest >> click: anElement [
	"Show the page that holds anElement (Settings or Games) when it isn't shown, then click it"

	#( #Settings #Games ) do: [ :page |
			anElement isAttachedToSceneGraph ifFalse: [
					app showPage: page.
					scripter settle ] ].
	scripter click onChildFromBlock: [ :root | anElement ].
	scripter syncContinue.
	scripter settle
]

{ #category : 'helpers' }
ChessCoachAppElementTest >> isInATab: anElement [

	| each |
	each := anElement.
	[ each notNil ] whileTrue: [
			(each isKindOf: ToTabButton) ifTrue: [ ^ true ].
			each := each parent ].
	^ false
]

{ #category : 'helpers' }
ChessCoachAppElementTest >> newAppElement [

	^ ChessCoachAppElement new
		  backgroundRunner: [ :work | work value ];
		  session: session;
		  yourself
]

{ #category : 'helpers' }
ChessCoachAppElementTest >> scripterOn: anAppElement [

	| aScripter |
	aScripter := BlDevScripter new.
	aScripter element: anAppElement.
	aScripter space extent: 1200 @ 700.
	aScripter settle.
	^ aScripter
]

{ #category : 'running' }
ChessCoachAppElementTest >> setUp [
	"Setup is marked done: the wizard has its own test. The tests start on Games, laid out."

	super setUp.
	api := LichessAPIClientStub withGames: 25.
	session := api newSessionOn: FileSystem memory root.
	session settings at: 'setupDone' put: true.
	app := self newAppElement.
	scripter := self scripterOn: app.
	app showPage: #Games.
	scripter settle.
	scripter settle
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testAHiddenPageFollowsTheTheme [
	"A page hidden while the theme changes has the new theme when shown"

	| settings button lightBackground |
	scripter space extent: 1200 @ 1200.
	app showPage: #Games.
	scripter settle.
	button := (app gamesPage allChildrenBreadthFirstSelect: [ :each | each isKindOf: ToButton ]) first.
	lightBackground := button background paint color.
	app showPage: #Settings.
	scripter settle.
	settings := app settingsElement.
	settings showSection: 'Appearance'.
	scripter settle.
	self click: (settings buttonLabeled: 'Dark').
	scripter settle.
	app showPage: #Games.
	scripter settle.
	self deny: button background paint color equals: lightBackground
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testASecondClickOrEscapeDeselectsTheGame [

	self click: app loginButton.
	self click: app loadMoreButton.
	scripter settle.
	self click: app gameRows first.
	self assert: app gameView isAttachedToSceneGraph.
	self click: app gameRows first.
	self assert: app selectedEntry isNil.
	self assert: app gameView isNil.
	self click: app gameRows first.
	self assert: app gameView isAttachedToSceneGraph.
	app gameRows first eventSimulator keyPress: KeyboardKey escape.
	scripter settle.
	self assert: app selectedEntry isNil.
	self assert: app gameView isNil
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testAnalysisBoardOpensInAClosableTabAndPausesTheQueue [

	| board |
	session analyser: (GameAnalyser engine: StockfishEngineStub new).
	board := app openAnalysisBoardAt: ChessPosition initial.
	scripter settle.
	self assert: board isAttachedToSceneGraph.
	self assert: session analysisQueue isPaused.
	board play: 'e2e4'.
	scripter settle.
	self assert: (board chessPosition pieceAt: 'e4') equals: 'P'.
	app closeTab: (app userData at: #analysisTab).
	scripter settle.
	self deny: session analysisQueue isPaused.
	self deny: (app userData includesKey: #analysisTab)
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testAppTheme [

	| settings |
	scripter space extent: 1200 @ 1200.
	app showPage: #Settings.
	scripter settle.
	settings := app settingsElement.
	settings showSection: 'Appearance'.
	scripter settle.
	self deny: (app space root localTheme isKindOf: ToRawDarkTheme).
	self click: (settings buttonLabeled: 'Dark').
	scripter settle.
	self assert: session settings appTheme equals: 'Dark'.
	self assert: (settings texts includes: '✓ Dark').
	self assert: (app space root localTheme isKindOf: ToRawDarkTheme).
	self click: (settings buttonLabeled: 'Light').
	scripter settle.
	self assert: session settings appTheme equals: 'Light'.
	self deny: (app space root localTheme isKindOf: ToRawDarkTheme)
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testArrowKeysMoveTheGameSelection [

	self click: app loginButton.
	self click: app loadMoreButton.
	app selectGameAt: 1.
	scripter settle.
	app gameList requestFocus.
	scripter keyClick: KeyboardKey down.
	scripter syncContinue.
	self assert: app selectedEntry equals: app games second.
	scripter keyClick: KeyboardKey up.
	scripter syncContinue.
	self assert: app selectedEntry equals: app games first
]

{ #category : 'tests - failures' }
ChessCoachAppElementTest >> testBackgroundFailuresNeverEscapeTheirProcess [
	"In the packaged app an unhandled error in a background process quits the app: every block the pages run in the background is guarded, logged and shown"

	self shouldnt: [ app backgroundRunner value: [ 1 / 0 ] ] raise: Error.
	scripter settle.
	self assert: (session errorLog contents includesSubstring: 'ZeroDivide')
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testBoardSettingsReachTheOpenOpeningTree [

	| element |
	self click: app loginButton.
	self click: app loadMoreButton.
	session explorer: LichessExplorerClientStub new.
	element := app openOpeningTree: app openings newTree.
	scripter settle.
	session settings at: 'boardTheme' put: 'Blue'.
	scripter settle.
	self assert: element board theme equals: 'Blue'
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testClickingTheDropdownsFiltersTheGames [

	| games |
	session login.
	session loadMoreGames.
	app showPage: #Games.
	scripter settle.
	games := app games.
	session saveReview: (session newReviewFor: games first).
	scripter settle.
	self choose: 'In progress' in: app reviewSelect.
	self assert: app games size equals: 1.
	(Delay forMilliseconds: 600) wait.
	self choose: 'All reviews' in: app reviewSelect.
	self assert: app games size equals: games size
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testClosingTheShownGamePageGoesBackToGames [

	self click: app loginButton.
	self click: app loadMoreButton.
	app selectGameAt: 1.
	scripter settle.
	app playThrough: app selectedEntry.
	scripter settle.
	app closeTab: app playThroughTab.
	scripter settle.
	self assert: app gameView isAttachedToSceneGraph
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testCoachAndPlayThroughOpenInClosableTabs [

	| coach coachTab |
	self click: app loginButton.
	self click: app loadMoreButton.
	app selectGameAt: 1.
	scripter settle.
	app gameView newAnalysis.
	scripter settle.
	coach := app coach.
	self assert: coach isAttachedToSceneGraph.
	self
		assert: (app navigation items asArray collect: [ :each | each id ])
		equals: #( #Home #Stats #Games #Openings #Endgames #Settings #Help #Coach ).
	coachTab := app navigation items asArray last.
	app showPage: #Stats.
	scripter settle.
	self assert: (coach review instVarNamed: #pausedAt) notNil.
	app showTab: coachTab.
	scripter settle.
	self assert: (coach review instVarNamed: #pausedAt) isNil.
	app playThrough: app selectedEntry.
	scripter settle.
	self assert: app navigation items size equals: 9.
	app navigation removeItem: coachTab.
	scripter settle.
	self assert: app coach isNil.
	self assert: app navigation items size equals: 8
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testEndgamesPage [

	| endgames |
	self click: app loginButton.
	self click: app loadMoreButton.
	app showPage: #Endgames.
	scripter settle.
	endgames := app endgamesElement.
	self assert: endgames isAttachedToSceneGraph.
	scripter settle.
	self assert: endgames stats notNil.
	self assert: endgames maxPieces equals: 4
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testEveryPageTitleIsAtTheSamePlace [
	"The page titles, not the tab labels with the same text"

	| places |
	places := #( #Stats #Games #Settings ) collect: [ :page |
			          | title |
			          app showPage: page.
			          scripter settle.
			          scripter settle.
			          app space root allChildrenBreadthFirstDo: [ :each |
					          ((each isKindOf: ToLabel) and: [
						           each text asString = page asString and: [ each isAttachedToSceneGraph and: [ (self isInATab: each) not ] ] ])
						          ifTrue: [ title := each ] ].
			          title bounds inSpace topLeft ].
	self assert: places asSet size = 1 description: places printString
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testGamesFilterByReviewState [

	| games |
	session login.
	session loadMoreGames.
	scripter settle.
	games := app games.
	session saveReview: (session newReviewFor: games first).
	scripter settle.
	self assert: (app isReviewed: games first).
	self assert: (app reviewStateOf: games first) equals: 'inProgress'.
	self deny: (app isReviewed: games second).
	app filterByReview: 'unreviewed'.
	scripter settle.
	self assert: app games size equals: games size - 1.
	app filterByReview: 'inProgress'.
	scripter settle.
	self assert: app games size equals: 1.
	app filterByReview: 'reviewed'.
	scripter settle.
	self assert: app games isEmpty.
	app filterByReview: nil.
	scripter settle.
	self assert: app games size equals: games size
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testGamesListedWhileOnStatsShowLater [
	"As at startup with reviews: the list is filled while the app is on Stats, then the Games page is opened"

	app showPage: #Stats.
	scripter settle.
	self click: app loginButton.
	self click: app loadMoreButton.
	scripter settle.
	app showPage: #Games.
	scripter settle.
	app selectGameAt: 1.
	scripter settle.
	self deny: scripter space hasLayoutError.
	self assert: app gameView isAttachedToSceneGraph
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testHelpGroupsAreNotCollapsible [

	| groups |
	app showPage: #Help.
	scripter settle.
	groups := app helpElement allChildrenBreadthFirstSelect: [ :each | each isKindOf: MMGroupElement ].
	self assert: groups notEmpty.
	self deny: (groups anySatisfy: [ :each | each isCollapsible ])
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testHelpIconOpensItsTooltipOnClick [

	| icon helpScripter |
	icon := ChessCoachWidgets help: 'Some help'.
	helpScripter := BlDevScripter new.
	helpScripter element: (ToElement new
			 fitContent;
			 padding: (BlInsets all: 30);
			 addChild: icon;
			 yourself).
	helpScripter settle.
	helpScripter click onChildFromBlock: [ :root | icon ].
	helpScripter syncContinue.
	helpScripter settle.
	self assert: icon currentTooltipWindow notNil.
	self assert: icon currentTooltipWindow isOpened
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testHelpShowsTheCurrentThresholds [

	| help |
	session settings at: 'zoneDecisiveCentipawns' put: 420.
	app helpElement session: session.
	help := app helpElement.
	self assert: (help heuristicsText first includesSubstring: '4.2').
	self assert: (help mistakeTypesText anySatisfy: [ :each |
			 each beginsWith: 'Perception' ]).
	self assert:
		help mistakeTypesText size > MistakeTaxonomy default tags size
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testHomeIsThePageItOpensOn [

	| other |
	other := self newAppElement.
	self assert: other navigation items asArray first id equals: #Home.
	other home update.
	self assert: other home children notEmpty
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testLichessErrorIsShownInline [

	self click: app loginButton.
	api error: (LichessError new messageText: 'rate limited').
	self click: app loadMoreButton.
	self assert: app statusLabel text asString equals: 'rate limited'
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testLichessUsernameInSettings [

	| settings |
	app showPage: #Settings.
	scripter settle.
	settings := app settingsElement.
	self deny: app loadMoreButton isEnabled.
	settings lichessField text: 'alice'.
	settings validateLichess.
	scripter settle.
	self assert: session username equals: 'alice'.
	self deny: session isLoggedIn.
	self assert: (settings texts includes: 'OK: alice').
	self assert: app loadMoreButton isEnabled
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testLoadMoreAddsRows [

	| texts |
	self click: app loginButton.
	self click: app loadMoreButton.
	self assert: app games size equals: 20.
	texts := OrderedCollection new.
	app gameTable allChildrenBreadthFirstDo: [ :each |
		(each isKindOf: ToLabel) ifTrue: [ texts add: each text asString ] ].
	self assert: (texts includesAll:
			 #( 'White' 'Black' 'Result' 'Date' 'Time control' 'alice' 'Stockfish level 3'
			    '1-0' '1970-01-01' ))
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testLoadMoreButtonIsVisibleBelowTheList [

	| buttonBounds target |
	buttonBounds := app loadMoreButton bounds inSpace bounds.
	self assert: buttonBounds height > 0.
	self assert: buttonBounds bottom <= 700.
	target := app space root findMouseEventTargetAt: buttonBounds center.
	self assert: (target == app loadMoreButton or: [
			 target allParentsInclude: app loadMoreButton ])
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testLoginShowsLogoutButton [

	self click: app loginButton.
	self assert: app loginButton labelText asString equals: 'Logout'.
	self assert: app loadMoreButton isEnabled
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testLogoutKeepsGamesListed [

	self click: app loginButton.
	self click: app loadMoreButton.
	self click: app loginButton.
	self assert: app loginButton labelText asString equals: 'Login'.
	self assert: app games size equals: 20
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testNavigation [

	| games stats header |
	self assert: app gamesPage isAttachedToSceneGraph description: 'starts on Games without reviews'.
	self deny: app dashboard isAttachedToSceneGraph.
	header := app navigation header.
	self assert: header bounds inSpace left equals: 0.
	self assert: header height > header width description: 'tabs in a column on the left'.
	app showPage: #Stats.
	scripter settle.
	self assert: app dashboard isAttachedToSceneGraph.
	self deny: app gamesPage isAttachedToSceneGraph.
	games := app gamesPage.
	app showPage: #Games.
	scripter settle.
	self assert: app gamesPage == games description: 'pages are kept'.
	stats := app pageButton: #Stats.
	self assert: stats labelText asString equals: 'Stats'
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testNewAnalysisMarksThenReviewsAndIsListed [

	| engine queue coach review |
	self click: app loginButton.
	self click: app loadMoreButton.
	engine := StockfishEngineStub new.
	session analyser: (GameAnalyser engine: engine).
	session explorer: LichessExplorerClientStub new.
	session classifier:
		(AnswerClassifier client: (OllamaClientStub new replyContent: '{"tags":[]}') taxonomy: MistakeTaxonomy default).
	queue := AnalysisQueue session: session analyser: (GameAnalyser engine: engine).
	session analysisQueue: queue.
	app selectGameAt: 2.
	scripter settle.
	app gameView newAnalysis.
	scripter settle.
	coach := app coach.
	self assert: coach mode equals: #marking.
	self assert: queue pendingGameIds first equals: app games second gameId.
	coach showPly: 1.
	coach noteField text: 'felt wrong'.
	coach markShown.
	review := coach review.
	self assert: (review isMarked: 1).
	coach doneMarking.
	scripter settle.
	self assert: coach mode equals: #moment.
	self assert: coach shownMoment ply equals: 1.
	self assert: coach shownMoment isMarked.
	coach stop.
	scripter settle.
	self assert: coach mode equals: #list.
	app exitCoach.
	scripter settle.
	self assert: app coach isNil.
	self assert: app gameView isAttachedToSceneGraph.
	self assert: (app gameView reviewsZone children first children first labelText asString beginsWith: 'Analysis 1 · ').
	session deleteReview: review.
	app gameView updateReviews.
	self assert: (session reviewsFor: app selectedEntry) isEmpty.
	self assert: app gameView reviewsZone children first text asString equals: 'No analysis yet.'
]

{ #category : 'tests - failures' }
ChessCoachAppElementTest >> testOllamaTestFailureIsShownNotFatal [
	"Faouzi's hard quit: a failing Test (here, a reply that isn't JSON) used a non-local return inside the background block"

	| settings |
	session classifier: (AnswerClassifier client: (OllamaClientStub new replyContent: 'not json') taxonomy: MistakeTaxonomy default).
	scripter space extent: 1200 @ 1800.
	app showPage: #Settings.
	scripter settle.
	settings := app settingsElement.
	settings showSection: 'Analysis'.
	scripter settle.
	self shouldnt: [ settings testModel ] raise: Error.
	scripter settle.
	self assert: (settings texts anySatisfy: [ :each | each beginsWith: 'Error: ' ])
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testOnlyReviewedGamesAreQueuedForAnalysis [

	| queue |
	self click: app loginButton.
	self click: app loadMoreButton.
	queue := AnalysisQueue session: session analyser: (GameAnalyser engine: StockfishEngineStub new).
	session analysisQueue: queue.
	app startBackgroundAnalysis.
	app updateFromSession.
	self assert: queue pendingGameIds isEmpty.
	app selectGameAt: 2.
	scripter settle.
	app gameView newAnalysis.
	scripter settle.
	self assert: queue pendingGameIds asArray equals: { app games second gameId }.
	queue stop
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testOpeningsBuildAnOpeningTree [

	| tree element |
	self click: app loginButton.
	self click: app loadMoreButton.
	session explorer: LichessExplorerClientStub new.
	app showPage: #Openings.
	scripter settle.
	self assert: app openings isAttachedToSceneGraph.
	tree := app openings newTree.
	self assert: tree ratings equals: #(  ).
	element := app openOpeningTree: tree.
	scripter settle.
	scripter settle.
	self assert: element isAttachedToSceneGraph.
	self assert: element message equals: nil.
	self assert: tree builtOn notNil.
	self assert: session openingTrees size equals: 1
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testOpeningsDropdownListsItsOptions [

	| select |
	select := OpeningsElement new newSelect: {
			          ('One' -> 1).
			          ('Two' -> 2) }.
	scripter space root addChild: select popupListElement.
	scripter settle.
	self assert: select popupListElement isAttachedToSceneGraph.
	self assert: select selectedDataItem value equals: 1
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testRowsShowTheAnalysisState [

	| queue first |
	self click: app loginButton.
	self click: app loadMoreButton.
	queue := AnalysisQueue session: session analyser: (GameAnalyser engine: StockfishEngineStub new).
	session analysisQueue: queue.
	queue enqueueUnanalysed.
	scripter settle.
	first := app games first.
	self assert: (app analysisIconNameFor: first) equals: 'outlined_hourglassempty'.
	self assert: (app analysisLabel text asString includesSubstring: '20 games left').
	queue runNext.
	scripter settle.
	self assert: (app analysisIconNameFor: first) equals: 'outlined_checkcircle'.
	self assert: (app analysisLabel text asString includesSubstring: '19 games left')
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testSelectingARowOpensTheGameView [

	| info |
	self click: app loginButton.
	self click: app loadMoreButton.
	scripter settle.
	self click: app gameRows first.
	self assert: app gameView isAttachedToSceneGraph.
	self assert: app selectedEntry == app games first.
	self assert: app gameView reviewsZone children first text asString equals: 'No analysis yet.'.
	info := app gameView infoLines.
	self assert: (info first beginsWith: 'White: ').
	self assert: (info second beginsWith: 'Black: ').
	self assert: info last equals: 'Stockfish: not analysed yet'
]

{ #category : 'tests - failures' }
ChessCoachAppElementTest >> testSettingsBackgroundFailureInARealProcess [
	"The failure Faouzi hit: in a forked process (as in the packaged app) a non-local return from the background block, after its method returned, is a BlockCannotReturn nobody handles"

	| settings escaped done label |
	done := Semaphore new.
	settings := app settingsElement.
	settings backgroundRunner: [ :work |
			[
				[ work value ]
					on: Error
					do: [ :error | escaped := error ].
				done signal ] fork ].
	label := ToLabel new.
	settings
		inBackground: [ 1 / 0 ]
		then: [ :result |  ]
		showingErrorsIn: label.
	self assert: (done waitTimeoutMilliseconds: 5000) not.
	self assert: escaped isNil
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testSettingsPage [

	| settings chessCom |
	chessCom := ChessComAPIClientStub new.
	chessCom at: 'https://api.chess.com/pub/player/bob' answer: (Dictionary new
			 at: 'username' put: 'bob';
			 yourself).
	session chessComAPIClient: chessCom.
	session analyser: (GameAnalyser engine: StockfishEngineStub new).
	session classifier: (AnswerClassifier
			 client: (OllamaClientStub new replyContent: '{"tags":[{"tag":"missed-opponent-threat","confidence":0.9}]}')
			 taxonomy: MistakeTaxonomy default).
	"The whole page fits without scrolling"
	scripter space extent: 1200 @ 1800.
	app showPage: #Settings.
	scripter settle.
	settings := app settingsElement.
	self assert: settings isAttachedToSceneGraph.
	settings showSection: 'Analysis'.
	scripter settle.
	self assert: (settings texts includes: 'Depth: 18').
	settings showSection: 'Accounts'.
	scripter settle.
	self click: (settings buttonLabeled: '+').
	self assert: session settings gamesPerLoad equals: 30.
	self assert: (settings texts includes: 'Games per Load more: 30').
	settings showSection: 'Appearance'.
	scripter settle.
	self click: (settings buttonLabeled: 'Livius').
	self assert: session settings pieceSet equals: 'Livius'.
	self assert: (settings previewBoard pieceSet isKindOf: LiviusPieceSet).
	self click: (settings buttonLabeled: 'Blue').
	self assert: session settings boardTheme equals: 'Blue'.
	self assert: settings previewBoard theme equals: 'Blue'.
	settings showSection: 'Accounts'.
	scripter settle.
	settings chessComField text: 'nobody'.
	self click: (settings buttonLabeled: 'Validate').
	self assert: (settings texts includes: 'Not found: no such Chess.com player').
	self assert: session chessComUsername isNil.
	settings chessComField text: 'Bob'.
	"A second click on the same button right away would count as a double click"
	settings validateChessCom.
	scripter settle.
	self assert: session chessComUsername equals: 'Bob'.
	settings showSection: 'Analysis'.
	scripter settle.
	self click: (settings buttonLabeled: 'Test').
	self assert: (settings texts includes: 'OK: Stockfish stub').
	settings showSection: 'Analysis'.
	scripter settle.
	self click: (settings buttonLabeled: 'Load models').
	self assert: (settings texts includes: '2 models installed').
	self choose: (settings buttonLabeled: 'llama3.1:8b').
	self assert: session settings ollamaModel equals: 'llama3.1:8b'.
	self assert: (settings texts includes: 'Validated only with qwen2.5:7b-instruct').
	settings showSection: 'Analysis'.
	scripter pulse.
	self click: (settings buttonLabeled: '✓ Long thinks').
	self deny: (session settings at: 'findLongThinks')
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testSettingsShowTheAttribution [

	| texts |
	app showPage: #Settings.
	scripter settle.
	app settingsElement showSection: 'About'.
	scripter settle.
	texts := OrderedCollection new.
	app settingsElement allChildrenBreadthFirstDo: [ :each |
			(each isKindOf: ToLabel) ifTrue: [ texts add: each text asString ].
			(each isKindOf: ToButton) ifTrue: [ each label ifNotNil: [ :label | texts add: label text asString ] ] ].
	self assert: (texts anySatisfy: [ :each | each includesSubstring: 'Done with Pharo' ]).
	self assert: (texts anySatisfy: [ :each | each includesSubstring: 'Copyright © 2026 Guille Polito' ]).
	self assert: (texts anySatisfy: [ :each | each includesSubstring: 'MIT License' ]).
	self assert: (texts includes: 'https://github.com/guillep/chess-coach')
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testSettingsTabsShowOneSection [

	| settings shown |
	app showPage: #Settings.
	scripter settle.
	settings := app settingsElement.
	settings showSection: 'About'.
	scripter settle.
	shown := settings shownSections.
	self assert: shown size equals: 1.
	self assert: settings indexButtons size equals: 4
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testSetupWizard [

	| wizard |
	session settings at: 'setupDone' put: false.
	self assert: session isFirstRun.
	wizard := app showWizard.
	scripter settle.
	self deny: app navigation isAttachedToSceneGraph.
	self assert: wizard currentStep equals: #welcome.
	wizard next.
	self assert: wizard currentStep equals: #accounts.
	self assert: (wizard texts includes: 'Login').
	session login.
	wizard next.
	self assert: (wizard texts includes: 'If Test fails, install it with: brew install stockfish').
	wizard next.
	self assert: wizard currentStep equals: #ollama.
	wizard next.
	self assert: wizard currentStep equals: #done.
	wizard finish.
	scripter settle.
	self assert: (session settings at: 'setupDone').
	self assert: app navigation isAttachedToSceneGraph.
	self assert: app games size equals: 20.
	self deny: session isFirstRun
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testShowInTheHomeNotificationOpensGames [

	| show |
	session notifications post: (MMNotification
			 key: 'games'
			 kind: #newGames
			 title: '2 new games'
			 text: '').
	app showPage: #Home.
	scripter settle.
	app home update.
	scripter settle.
	app home allChildrenBreadthFirstDo: [ :each |
		(each isKindOf: ToButton) ifTrue: [ (each label notNil and: [ each label text asString = 'Show' ]) ifTrue: [ show := each ] ] ].
	BlSpace simulateClickOn: show.
	scripter settle.
	self assert: app navigation selecter selectedIndexes asArray equals: #( 3 )
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testSortingKeepsTheShownGameSelected [

	| reviewed column |
	session login.
	session loadMoreGames.
	scripter settle.
	reviewed := app games last.
	session saveReview: (session newReviewFor: reviewed).
	scripter settle.
	app selectGameAt: app games size.
	scripter settle.
	column := app gameTable columns last.
	column nextSort.
	app gameTable dispatchEvent: (ToTableColumnSortRequestEvent column: column).
	scripter settle.
	self assert: (app games first == reviewed or: [ app games last == reviewed ]).
	self deny: app games last == reviewed description: 'reviewed games first'.
	self assert: (app games at: app gameList selectionModel firstIndex) == reviewed
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testStartsLoggedOut [

	self assert: app loginButton labelText asString equals: 'Login'.
	self assert: app loadMoreButton isDisabled.
	self assert: app games isEmpty.
	self assert: app gameView isNil
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testStatsAndOpeningsRememberTheChoices [

	| openings |
	app showPage: #Stats.
	scripter settle.
	app dashboard chooseSpeed: 'blitz'.
	scripter settle.
	self assert: (session settings at: 'statsSpeed') equals: 'blitz'.
	app dashboard speed: nil.
	app updateDashboard.
	self assert: app dashboard speed equals: 'blitz'.
	session settings at: 'openingsColor' put: 'black'.
	session settings at: 'openingsPeriod' put: 30.
	openings := OpeningsElement new.
	openings session: session.
	self assert: openings newTree color equals: #black.
	self assert: openings newTree period equals: 30
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testStatsFilterByTimeControl [

	app showPage: #Stats.
	scripter settle.
	app dashboard chooseSpeed: 'rapid'.
	scripter settle.
	self assert: app dashboard speed equals: 'rapid'.
	self assert: (app dashboard
			 allChildrenBreadthFirstDetect: [ :each |
			 (each isKindOf: ToToggleButton) and: [ each isChecked and: [ each labelText asString = '✓ Rapid' ] ] ]
			 ifFound: [ :each | true ]
			 ifNone: [ false ])
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testSwitchingBackToGamesWithGamesListed [
	"The list is reloaded while its page is hidden; the selection is kept and the page lays out again when it comes back"

	self click: app loginButton.
	self click: app loadMoreButton.
	app selectGameAt: 3.
	scripter settle.
	app showPage: #Stats.
	scripter settle.
	app updateFromSession.
	scripter settle.
	app showPage: #Games.
	scripter settle.
	self assert: app selectedEntry == app games third.
	app selectGameAt: 2.
	scripter settle.
	self deny: scripter space hasLayoutError.
	self assert: app gameView isAttachedToSceneGraph
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testTheBellShowsUnreadNotifications [

	self deny: app bellBadge isVisible description: 'no dot at first'.
	session notifications post: (MMNotification
			 key: 'new-games'
			 kind: #newGames
			 title: '2 new games'
			 text: 'Downloaded from your accounts').
	scripter settle.
	self assert: app bellBadge isVisible description: 'dot after posting'.
	self assert: app bell bounds inSpace right > (app space extent x - 60) description: 'bell at the right'.
	BlSpace simulateMouseDownOn: app bell.
	scripter settle.
	self assert: app notificationsWindow currentWindow notNil description: 'popup open'.
	self assert: session notifications unreadCount equals: 0.
	scripter settle.
	self deny: app bellBadge isVisible description: 'no dot once read'
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testTheGameListScrollbarIsBesideTheRows [

	| scrollbar |
	self click: app loginButton.
	self click: app loadMoreButton.
	scripter settle.
	scrollbar := app gameList children detect: [ :each | each isKindOf: ToScrollbarElement ].
	self assert: scrollbar constraints ignoredByLayout.
	self
		assert: app gameList innerElement bounds inSpace bottom
		closeTo: app gameList bounds inSpace bottom - app gameList padding bottom
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testTheGamePaneIsAsWideAsTheCoachPanelAndTheTableTakesTheRest [

	| table pane |
	scripter space extent: 1400 @ 800.
	app showPage: #Games.
	scripter settle.
	table := app gameTable.
	pane := table parent children last.
	self assert: pane width equals: 360.
	self assert: table width + table margin right + pane width equals: table parent width
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testTheGameTableKeepsItsColumnsWhenFirstShownFromAnotherPage [
	"The app opens on Stats when there are reviewed mistakes: the table is first laid out in a hidden tab"

	| statsApp statsScripter lefts |
	statsApp := ChessCoachAppElement session: session.
	statsApp showPage: #Stats.
	statsScripter := self scripterOn: statsApp.
	statsApp showPage: #Games.
	4 timesRepeat: [ statsScripter settle ].
	lefts := statsApp gameTable header cellContainers collect: [ :each | each bounds inSpace left ].
	self assert: lefts asSet size equals: lefts size
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testTheLogoNeedsNoRepository [
	"The packaged app has no Iceberg repository: the logo comes from the code"

	self assert: (ChessCoachWidgets logoForm: 32) extent equals: 32 @ 32.
	#( #logoForm: #embeddedLogoPng ) do: [ :selector |
			self deny:
				((ChessCoachWidgets class >> selector) sourceCode
					 includesSubstring: 'IceRepository') ]
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testTimeControlDropdownSaysWhatItFilters [

	app showPage: #Games.
	scripter settle.
	self assert: app speedSelect selectedDataItem key equals: 'All time controls'
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testUnexpectedErrorIsShownAndLogged [

	self click: app loginButton.
	api error: (ZeroDivide new messageText: 'boom').
	self click: app loadMoreButton.
	self assert: (app statusLabel text asString beginsWith:
			 'Something went wrong: ZeroDivide: boom').
	self assert:
		(session errorLog contents includesSubstring: 'ZeroDivide: boom')
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testUpdateButtonIsEnabledWhenANewerVersionExists [

	self deny: app updateButton isEnabled.
	session updater: (MMUpdaterStub new
			 current: 'v1.1.1' tags: #( 'v1.2.0' ) failure: nil;
			 yourself).
	session checkForUpdate.
	scripter settle.
	self assert: app updateButton isEnabled.
	self assert: app updateButton labelText asString equals: 'Update to v1.2.0'.
	app updateApp.
	scripter settle.
	self deny: app updateButton isAttachedToSceneGraph
]
