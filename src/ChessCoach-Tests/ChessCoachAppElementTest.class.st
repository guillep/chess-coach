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

	aButton eventSimulator click.
	scripter settle
]

{ #category : 'support' }
ChessCoachAppElementTest >> choose: aString in: aSelect [
	"Click the dropdown, which opens its list, and click the option showing aString. A long press closes the list on release, so the press and release go together"

	| option |
	aSelect eventSimulator click.
	scripter settle.
	option := nil.
	aSelect popupListElement allChildrenBreadthFirstDo: [ :each |
		(each isKindOf: ToLabel) ifTrue: [ each text asString = aString ifTrue: [ option := each ] ] ].
	self assert: option notNil description: 'option listed'.
	option eventSimulator click.
	scripter settle
]

{ #category : 'helpers' }
ChessCoachAppElementTest >> click: anElement [
	"Show the page that holds anElement (Settings or Games) when it isn't shown, then click it"

	#( #Settings #Games ) do: [ :page | anElement isAttachedToSceneGraph ifFalse: [ self uiDo: [ app showPage: page ] ] ].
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
	self
		uiDo: [
				aScripter element: anAppElement.
				aScripter space extent: 1200 @ 700 ]
		in: aScripter space.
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
	self uiDo: [ app showPage: #Games ]
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testAHiddenPageFollowsTheTheme [
	"A page hidden while the theme changes has the new theme when shown"

	| settings button lightBackground |
	self uiDo: [ scripter space extent: 1200 @ 1200 ].
	self uiDo: [ app showPage: #Games ].
	button := (app gamesPage allChildrenBreadthFirstSelect: [ :each | each isKindOf: ToButton ]) first.
	lightBackground := button background paint color.
	self uiDo: [ app showPage: #Settings ].
	settings := app settingsElement.
	self uiDo: [ settings showSection: 'Appearance' ].
	self click: (settings buttonLabeled: 'Dark').
	scripter settle.
	self uiDo: [ app showPage: #Games ].
	self deny: button background paint color equals: lightBackground
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testAnalysisBoardOpensInAClosableTabAndPausesTheQueue [

	| board |
	session analyser: (GameAnalyser engine: StockfishEngineStub new).
	self uiDo: [ board := app openAnalysisBoardAt: ChessPosition initial ].
	self assert: board isAttachedToSceneGraph.
	self assert: session analysisQueue isPaused.
	self uiDo: [ board play: 'e2e4' ].
	self assert: (board chessPosition pieceAt: 'e4') equals: 'P'.
	self uiDo: [ app closeTab: (app userData at: #analysisTab) ].
	self deny: session analysisQueue isPaused.
	self deny: (app userData includesKey: #analysisTab)
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testAppTheme [

	| settings |
	self uiDo: [ scripter space extent: 1200 @ 1200 ].
	self uiDo: [ app showPage: #Settings ].
	settings := app settingsElement.
	self uiDo: [ settings showSection: 'Appearance' ].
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
	self uiDo: [
			app selectGameAt: 1.
			app gameList requestFocus ].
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

	self shouldnt: [ self uiDo: [ app backgroundRunner value: [ 1 / 0 ] ] ] raise: Error.
	self assert: (session errorLog contents includesSubstring: 'ZeroDivide')
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testBoardSettingsReachTheOpenOpeningTree [

	| element |
	self click: app loginButton.
	self click: app loadMoreButton.
	session explorer: LichessExplorerClientStub new.
	self uiDo: [ element := app openOpeningTree: app openings newTree ].
	self uiDo: [ session settings at: 'boardTheme' put: 'Blue' ].
	self assert: element board theme equals: 'Blue'
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testClickingTheDropdownsFiltersTheGames [

	| games |
	self uiDo: [
			session login.
			session loadMoreGames.
			app showPage: #Games ].
	games := app games.
	self uiDo: [ session saveReview: (session newReviewFor: games first) ].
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
	self uiDo: [ app selectGameAt: 1 ].
	self uiDo: [ app playThrough: app selectedEntry ].
	self uiDo: [ app closeTab: app playThroughTab ].
	self assert: app gameView isAttachedToSceneGraph
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testCoachAndPlayThroughOpenInClosableTabs [

	| coach coachTab |
	self click: app loginButton.
	self click: app loadMoreButton.
	self uiDo: [ app selectGameAt: 1 ].
	self uiDo: [ app gameView newAnalysis ].
	coach := app coach.
	self assert: coach isAttachedToSceneGraph.
	self
		assert: (app navigation items asArray collect: [ :each | each id ])
		equals: #( #Home #Stats #Games #Openings #Endgames #Settings #Help #Coach ).
	coachTab := app navigation items asArray last.
	self uiDo: [ app showPage: #Stats ].
	self assert: (coach review instVarNamed: #pausedAt) notNil.
	self uiDo: [ app showTab: coachTab ].
	self assert: (coach review instVarNamed: #pausedAt) isNil.
	self uiDo: [ app playThrough: app selectedEntry ].
	self assert: app navigation items size equals: 9.
	self uiDo: [ app navigation removeItem: coachTab ].
	self assert: app coach isNil.
	self assert: app navigation items size equals: 8
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testEndgamesPage [

	| endgames |
	self click: app loginButton.
	self click: app loadMoreButton.
	self uiDo: [ app showPage: #Endgames ].
	endgames := app endgamesElement.
	self assert: endgames isAttachedToSceneGraph.
	scripter settle.
	self assert: endgames stats notNil.
	self assert: endgames maxPieces equals: 4
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testEscapeDeselectsTheGame [

	self click: app loginButton.
	self click: app loadMoreButton.
	self click: app gameRows first.
	self assert: app gameView isAttachedToSceneGraph.
	app gameRows first eventSimulator keyPress: KeyboardKey escape.
	scripter settle.
	self assert: app selectedEntry isNil.
	self assert: app gameView isNil
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testEveryPageTitleIsAtTheSamePlace [
	"The page titles, not the tab labels with the same text"

	| places |
	places := #( #Stats #Games #Settings ) collect: [ :page |
			          | title |
			          self uiDo: [ app showPage: page ].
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
	self uiDo: [
			session login.
			session loadMoreGames ].
	games := app games.
	self uiDo: [ session saveReview: (session newReviewFor: games first) ].
	self assert: (app isReviewed: games first).
	self assert: (app reviewStateOf: games first) equals: 'inProgress'.
	self deny: (app isReviewed: games second).
	self uiDo: [ app filterByReview: 'unreviewed' ].
	self assert: app games size equals: games size - 1.
	self uiDo: [ app filterByReview: 'inProgress' ].
	self assert: app games size equals: 1.
	self uiDo: [ app filterByReview: 'reviewed' ].
	self assert: app games isEmpty.
	self uiDo: [ app filterByReview: nil ].
	self assert: app games size equals: games size
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testGamesListedWhileOnStatsShowLater [
	"As at startup with reviews: the list is filled while the app is on Stats, then the Games page is opened"

	self uiDo: [ app showPage: #Stats ].
	self click: app loginButton.
	self click: app loadMoreButton.
	scripter settle.
	self uiDo: [ app showPage: #Games ].
	self uiDo: [ app selectGameAt: 1 ].
	self deny: scripter space hasLayoutError.
	self assert: app gameView isAttachedToSceneGraph
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testHelpGroupsAreNotCollapsible [

	| groups |
	self uiDo: [ app showPage: #Help ].
	groups := app helpElement allChildrenBreadthFirstSelect: [ :each | each isKindOf: MMGroupElement ].
	self assert: groups notEmpty.
	self deny: (groups anySatisfy: [ :each | each isCollapsible ])
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testHelpIconOpensItsTooltipOnClick [

	| icon helpScripter |
	icon := ChessCoachWidgets help: 'Some help'.
	helpScripter := BlDevScripter new.
	self
		uiDo: [
				helpScripter element: (ToElement new
						 fitContent;
						 padding: (BlInsets all: 30);
						 addChild: icon;
						 yourself) ]
		in: helpScripter space.
	helpScripter click onChildFromBlock: [ :root | icon ].
	helpScripter syncContinue.
	helpScripter settle.
	self assert: icon currentTooltipWindow notNil.
	self assert: icon currentTooltipWindow isOpened
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testHelpShowsTheCurrentThresholds [

	| help |
	self uiDo: [
			session settings at: 'zoneDecisiveCentipawns' put: 420.
			app helpElement session: session ].
	help := app helpElement.
	self assert: (help heuristicsText first includesSubstring: '4.2').
	self assert: (help mistakeTypesText anySatisfy: [ :each | each beginsWith: 'Perception' ]).
	self assert: help mistakeTypesText size > MistakeTaxonomy default tags size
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
	self uiDo: [ app showPage: #Settings ].
	settings := app settingsElement.
	self deny: app loadMoreButton isEnabled.
	self uiDo: [
			settings lichessField text: 'alice'.
			settings validateLichess ].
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
	self uiDo: [ app showPage: #Stats ].
	self assert: app dashboard isAttachedToSceneGraph.
	self deny: app gamesPage isAttachedToSceneGraph.
	games := app gamesPage.
	self uiDo: [ app showPage: #Games ].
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
	self uiDo: [ app selectGameAt: 2 ].
	self uiDo: [ app gameView newAnalysis ].
	coach := app coach.
	self assert: coach mode equals: #marking.
	self assert: queue pendingGameIds first equals: app games second gameId.
	self uiDo: [
			coach showPly: 1.
			coach noteField text: 'felt wrong'.
			coach markShown ].
	review := coach review.
	self assert: (review isMarked: 1).
	self uiDo: [ coach doneMarking ].
	self assert: coach mode equals: #moment.
	self assert: coach shownMoment ply equals: 1.
	self assert: coach shownMoment isMarked.
	self uiDo: [ coach stop ].
	self assert: coach mode equals: #list.
	self uiDo: [ app exitCoach ].
	self assert: app coach isNil.
	self assert: app gameView isAttachedToSceneGraph.
	self assert: (app gameView reviewsZone children first children first labelText asString beginsWith: 'Analysis 1 · ').
	self uiDo: [
			session deleteReview: review.
			app gameView updateReviews ].
	self assert: (session reviewsFor: app selectedEntry) isEmpty.
	self assert: app gameView reviewsZone children first text asString equals: 'No analysis yet.'
]

{ #category : 'tests - failures' }
ChessCoachAppElementTest >> testOllamaTestFailureIsShownNotFatal [
	"Faouzi's hard quit: a failing Test (here, a reply that isn't JSON) used a non-local return inside the background block"

	| settings |
	session classifier: (AnswerClassifier client: (OllamaClientStub new replyContent: 'not json') taxonomy: MistakeTaxonomy default).
	self uiDo: [ scripter space extent: 1200 @ 1800 ].
	self uiDo: [ app showPage: #Settings ].
	settings := app settingsElement.
	self uiDo: [ settings showSection: 'Analysis' ].
	self shouldnt: [ self uiDo: [ settings testModel ] ] raise: Error.
	self assert: (settings texts anySatisfy: [ :each | each beginsWith: 'Error: ' ])
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testOnlyReviewedGamesAreQueuedForAnalysis [

	| queue |
	self click: app loginButton.
	self click: app loadMoreButton.
	queue := AnalysisQueue session: session analyser: (GameAnalyser engine: StockfishEngineStub new).
	self uiDo: [
			session analysisQueue: queue.
			app startBackgroundAnalysis.
			app updateFromSession ].
	self assert: queue pendingGameIds isEmpty.
	self uiDo: [ app selectGameAt: 2 ].
	self uiDo: [ app gameView newAnalysis ].
	self assert: queue pendingGameIds asArray equals: { app games second gameId }.
	queue stop
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testOpeningsBuildAnOpeningTree [

	| tree element |
	self click: app loginButton.
	self click: app loadMoreButton.
	session explorer: LichessExplorerClientStub new.
	self uiDo: [ app showPage: #Openings ].
	self assert: app openings isAttachedToSceneGraph.
	tree := app openings newTree.
	self assert: tree ratings equals: #(  ).
	self uiDo: [ element := app openOpeningTree: tree ].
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
	self uiDo: [ scripter space root addChild: select popupListElement ].
	self assert: select popupListElement isAttachedToSceneGraph.
	self assert: select selectedDataItem value equals: 1
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testRowsShowTheAnalysisState [

	| queue first |
	self click: app loginButton.
	self click: app loadMoreButton.
	queue := AnalysisQueue session: session analyser: (GameAnalyser engine: StockfishEngineStub new).
	self uiDo: [
			session analysisQueue: queue.
			queue enqueueUnanalysed ].
	first := app games first.
	self assert: (app analysisIconNameFor: first) equals: 'outlined_hourglassempty'.
	self assert: (app analysisLabel text asString includesSubstring: '20 games left').
	self uiDo: [ queue runNext ].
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
	"The whole page fits without scrolling""A second click on the same button right away would count as a double click"
	chessCom := ChessComAPIClientStub new.
	chessCom at: 'https://api.chess.com/pub/player/bob' answer: (Dictionary new
			 at: 'username' put: 'bob';
			 yourself).
	session chessComAPIClient: chessCom.
	session analyser: (GameAnalyser engine: StockfishEngineStub new).
	session classifier: (AnswerClassifier
			 client: (OllamaClientStub new replyContent: '{"tags":[{"tag":"missed-opponent-threat","confidence":0.9}]}')
			 taxonomy: MistakeTaxonomy default).
	self uiDo: [ scripter space extent: 1200 @ 1800 ].
	self uiDo: [ app showPage: #Settings ].
	settings := app settingsElement.
	self assert: settings isAttachedToSceneGraph.
	self uiDo: [ settings showSection: 'Analysis' ].
	self assert: (settings texts includes: 'Depth: 18').
	self uiDo: [ settings showSection: 'Accounts' ].
	self click: (settings buttonLabeled: '+').
	self assert: session settings gamesPerLoad equals: 30.
	self assert: (settings texts includes: 'Games per Load more: 30').
	self uiDo: [ settings showSection: 'Appearance' ].
	self click: (settings buttonLabeled: 'Livius').
	self assert: session settings pieceSet equals: 'Livius'.
	self assert: (settings previewBoard pieceSet isKindOf: LiviusPieceSet).
	self click: (settings buttonLabeled: 'Blue').
	self assert: session settings boardTheme equals: 'Blue'.
	self assert: settings previewBoard theme equals: 'Blue'.
	self uiDo: [
			settings showSection: 'Accounts'.
			settings chessComField text: 'nobody' ].
	self click: (settings buttonLabeled: 'Validate').
	self assert: (settings texts includes: 'Not found: no such Chess.com player').
	self assert: session chessComUsername isNil.
	self uiDo: [
			settings chessComField text: 'Bob'.
			settings validateChessCom ].
	self assert: session chessComUsername equals: 'Bob'.
	self uiDo: [ settings showSection: 'Analysis' ].
	self click: (settings buttonLabeled: 'Test').
	self assert: (settings texts includes: 'OK: Stockfish stub').
	self uiDo: [ settings showSection: 'Analysis' ].
	self click: (settings buttonLabeled: 'Load models').
	self assert: (settings texts includes: '2 models installed').
	self choose: (settings buttonLabeled: 'llama3.1:8b').
	self assert: session settings ollamaModel equals: 'llama3.1:8b'.
	self assert: (settings texts includes: 'Validated only with qwen2.5:7b-instruct').
	self uiDo: [ settings showSection: 'Analysis' ].
	self click: (settings buttonLabeled: '✓ Long thinks').
	self deny: (session settings at: 'findLongThinks')
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testSettingsShowTheAttribution [

	| texts |
	self uiDo: [ app showPage: #Settings ].
	self uiDo: [ app settingsElement showSection: 'About' ].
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
	self uiDo: [ app showPage: #Settings ].
	settings := app settingsElement.
	self uiDo: [ settings showSection: 'About' ].
	shown := settings shownSections.
	self assert: shown size equals: 1.
	self assert: settings indexButtons size equals: 4
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testSetupWizard [

	| wizard |
	self uiDo: [ session settings at: 'setupDone' put: false ].
	self assert: session isFirstRun.
	self uiDo: [ wizard := app showWizard ].
	self deny: app navigation isAttachedToSceneGraph.
	self assert: wizard currentStep equals: #welcome.
	self uiDo: [ wizard next ].
	self assert: wizard currentStep equals: #accounts.
	self assert: (wizard texts includes: 'Login').
	self uiDo: [
			session login.
			wizard next ].
	self assert: (wizard texts includes: 'If Test fails, install it with: brew install stockfish').
	self uiDo: [ wizard next ].
	self assert: wizard currentStep equals: #ollama.
	self uiDo: [ wizard next ].
	self assert: wizard currentStep equals: #done.
	self uiDo: [ wizard finish ].
	self assert: (session settings at: 'setupDone').
	self assert: app navigation isAttachedToSceneGraph.
	self assert: app games size equals: 20.
	self deny: session isFirstRun
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testShowInTheHomeNotificationOpensGames [

	| show |
	self uiDo: [
			session notifications post: (MMNotification
					 key: 'games'
					 kind: #newGames
					 title: '2 new games'
					 text: '') ].
	self uiDo: [ app showPage: #Home ].
	self uiDo: [ app home update ].
	app home allChildrenBreadthFirstDo: [ :each |
		(each isKindOf: ToButton) ifTrue: [ (each label notNil and: [ each label text asString = 'Show' ]) ifTrue: [ show := each ] ] ].
	show eventSimulator click.
	scripter settle.
	self assert: app navigation selecter selectedIndexes asArray equals: #( 3 )
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testSortingKeepsTheShownGameSelected [

	| reviewed column |
	self uiDo: [
			session login.
			session loadMoreGames ].
	reviewed := app games last.
	self uiDo: [ session saveReview: (session newReviewFor: reviewed) ].
	self uiDo: [ app selectGameAt: app games size ].
	column := app gameTable columns last.
	self uiDo: [
			column nextSort.
			app gameTable dispatchEvent: (ToTableColumnSortRequestEvent column: column) ].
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
	self uiDo: [ app showPage: #Stats ].
	self uiDo: [ app dashboard chooseSpeed: 'blitz' ].
	self assert: (session settings at: 'statsSpeed') equals: 'blitz'.
	self uiDo: [
			app dashboard speed: nil.
			app updateDashboard ].
	self assert: app dashboard speed equals: 'blitz'.
	self uiDo: [
			session settings at: 'openingsColor' put: 'black'.
			session settings at: 'openingsPeriod' put: 30 ].
	openings := OpeningsElement new.
	openings session: session.
	self assert: openings newTree color equals: #black.
	self assert: openings newTree period equals: 30
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testStatsFilterByTimeControl [

	self uiDo: [ app showPage: #Stats ].
	self uiDo: [ app dashboard chooseSpeed: 'rapid' ].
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
	self uiDo: [ app selectGameAt: 3 ].
	self uiDo: [ app showPage: #Stats ].
	self uiDo: [ app updateFromSession ].
	self uiDo: [ app showPage: #Games ].
	self assert: app selectedEntry == app games third.
	self uiDo: [ app selectGameAt: 2 ].
	self deny: scripter space hasLayoutError.
	self assert: app gameView isAttachedToSceneGraph
]

{ #category : 'tests' }
ChessCoachAppElementTest >> testTheBellShowsUnreadNotifications [

	self deny: app bellBadge isVisible description: 'no dot at first'.
	self uiDo: [
			session notifications post: (MMNotification
					 key: 'new-games'
					 kind: #newGames
					 title: '2 new games'
					 text: 'Downloaded from your accounts') ].
	self assert: app bellBadge isVisible description: 'dot after posting'.
	self assert: app bell bounds inSpace right > (app space extent x - 60) description: 'bell at the right'.
	app bell eventSimulator mouseDown.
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
	self uiDo: [ scripter space extent: 1400 @ 800 ].
	self uiDo: [ app showPage: #Games ].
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
	self uiDo: [ statsApp showPage: #Games ] in: statsScripter space.
	3 timesRepeat: [ statsScripter settle ].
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

	self uiDo: [ app showPage: #Games ].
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
	self uiDo: [ session checkForUpdate ].
	self assert: app updateButton isEnabled.
	self assert: app updateButton labelText asString equals: 'Update to v1.2.0'.
	self uiDo: [ app updateApp ].
	self deny: app updateButton isAttachedToSceneGraph
]

{ #category : 'helpers' }
ChessCoachAppElementTest >> uiDo: aBlock [
	"Run aBlock in the UI process of the app's space and wait until it settles"

	self uiDo: aBlock in: scripter space
]
