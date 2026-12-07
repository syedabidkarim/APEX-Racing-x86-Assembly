INCLUDE Irvine32.inc
INCLUDELIB winmm.lib

IFNDEF PlaySoundA
PlaySoundA PROTO STDCALL :DWORD, :DWORD, :DWORD
ENDIF

; Asynchronous WAV playback. New sounds replace earlier sounds.
; 20003h = SND_FILENAME + SND_ASYNC + SND_NODEFAULT.
PlayEffect MACRO soundFile
    pushfd
    pushad
    INVOKE PlaySoundA, ADDR soundFile, 0, 20003h
    popad
    popfd
ENDM

StopEffect MACRO
    pushfd
    pushad
    INVOKE PlaySoundA, 0, 0, 0
    popad
    popfd
ENDM

; Console racing game, MASM x86 / Irvine32
; All distances are in world units. Four world units = one console row.
SCREEN_W     EQU 120
SCREEN_H     EQU 29
CELL_COUNT   EQU SCREEN_W * SCREEN_H
LAP_LEN      EQU 320
RACE_LEN     EQU LAP_LEN * 3
CAR_COUNT    EQU 5
MAX_ITEMS    EQU 72              ; 24 items per lap, 3 laps
PLAYER_ROW   EQU 25
FRAME_MS     EQU 75
BOOST_TICKS  EQU 40
SLOW_TICKS   EQU 27
COIN_KIND    EQU 1
ROCK_KIND    EQU 2
BOOST_KIND   EQU 3
SHIELD_KIND  EQU 4
MAGNET_KIND  EQU 5
MAGNET_TICKS EQU 67             ; about five seconds at 75 ms/tick

.data
; WAV paths relative to the Visual Studio working directory.
coinSound      BYTE "sounds\coin.wav",0
crashSound     BYTE "sounds\crash.wav",0
boundarySound  BYTE "sounds\boundary.wav",0
boostSound     BYTE "sounds\boost.wav",0
shieldSound    BYTE "sounds\shield.wav",0
magnetSound    BYTE "sounds\magnet.wav",0
lapSound       BYTE "sounds\lap.wav",0
countdownSound BYTE "sounds\countdown.wav",0
startSound     BYTE "sounds\start.wav",0
finishSound    BYTE "sounds\finish.wav",0

; Menus and persistent score record (4-byte score + 32-byte name)
menuTitle BYTE 13,10,"    ******************Apex Racing******************",13,10,0
bestLabel BYTE 13,10,"    HIGH SCORE: ",0
byLabel BYTE "   BY: ",0
menuChoices BYTE 13,10,13,10,"    [1] Start race",13,10,"    [2] Instructions",13,10
            BYTE "    [3] Quit",13,10,13,10,"    Select: ",0
helpText BYTE 13,10,"    HOW TO PLAY",13,10,13,10
         BYTE "    A / D : steer left / right",13,10
         BYTE "    W / S : increase / decrease cruising speed",13,10
         BYTE "    P     : pause / resume",13,10
         BYTE "    X     : quit to main menu",13,10,13,10
         BYTE "    $  Yellow coin      +10",13,10
         BYTE "    #  Orange barrier   -10 and temporary slowdown",13,10
         BYTE "    +  Cyan booster      3 seconds of extra speed",13,10
         BYTE "    S  Green shield     Drive over it to block the next hit",13,10
         BYTE "    U  Green magnet     Drive over it; wider pickup for 5 seconds",13,10
         BYTE "    Car collision       -15",13,10
         BYTE "    Track boundary      -5",13,10
         BYTE "    Each lap            +50",13,10
         BYTE "    Finish bonus: 200 / 150 / 100 / 50 / 0",13,10,13,10
         BYTE "    Complete 3 laps in each of 2 levels against 4 rivals.",13,10
         BYTE "    Any car can take a booster. First to reach it wins.",13,10
         BYTE "    Press any key to return...",0
namePrompt BYTE 13,10,"    Enter driver name (max 31 characters): ",0
playerName BYTE 32 DUP(0)
scoreFile BYTE "HighScore.dat",0
highScore DWORD 0
highName BYTE 32 DUP(0)
emptyName BYTE "---",0
defaultName BYTE "Player",0
fileHandle DWORD ?
fileRecord BYTE 36 DUP(0)

resultTitle BYTE 13,10,"    R A C E   R E S U L T S",13,10,0
resPlayer BYTE "    Driver: ",0
resLevel BYTE "    Level completed: ",0
resRank BYTE "    Position: ",0
resOf BYTE " / 5",0
resScore BYTE "    Final score: ",0
resCoins BYTE "    Coins collected: ",0
resPenalty BYTE "    Total penalty points: ",0
resCollisions BYTE "    Car collisions: ",0
resObstacles BYTE "    Obstacle hits: ",0
resBoundary BYTE "    Boundary hits: ",0
resBest BYTE "    Highest score: ",0
resTime BYTE "    Time (s): ",0
resShield BYTE "    Shield blocks: ",0
resMagnet BYTE "    Magnet coins: ",0
resOrder BYTE 13,10,"    FINISHING ORDER",13,10,0
resIndent BYTE "    ",0
resDot BYTE ". ",0
rival1 BYTE "Rival 1 (Blue)",0
rival2 BYTE "Rival 2 (Green)",0
rival3 BYTE "Rival 3 (Yellow)",0
rival4 BYTE "Rival 4 (Purple)",0
carNames DWORD OFFSET playerName, OFFSET rival1, OFFSET rival2, OFFSET rival3, OFFSET rival4
resNext BYTE 13,10,"    [1] Next level",0
resChoices BYTE 13,10,"    [2] Race again     [3] Cancel",13,10,"    Select: ",0
rankBonus DWORD 200,150,100,50,0

; Current level and player statistics
currentLevel DWORD 1
gameScore DWORD 0
completedLaps DWORD 0
coinsCollected DWORD 0
penaltyPoints DWORD 0
collisionCount DWORD 0
obstacleHits DWORD 0
boundaryHits DWORD 0
playerRank DWORD 0
shieldActive DWORD 0             ; 0 = off, 1 = one hit protected
magnetTime DWORD 0               ; ticks remaining
shieldBlocks DWORD 0
magnetCoins DWORD 0
raceTicks DWORD 0
roadLeft DWORD 38
roadRight DWORD 81
roadWidth DWORD 44
coinCount DWORD 8
rockCount DWORD 3
boostCount DWORD 2
laneChanges DWORD 0
laneCenters DWORD 5 DUP(0)

; Parallel arrays: index 0 is the player, 1..4 are computer cars.
carX DWORD CAR_COUNT DUP(0)
carDist DWORD CAR_COUNT DUP(0)
oldDist DWORD CAR_COUNT DUP(0)
baseSpeed DWORD 4,2,3,4,5
carBoost DWORD CAR_COUNT DUP(0)
carSlow DWORD CAR_COUNT DUP(0)
carLane DWORD CAR_COUNT DUP(0)
carDone DWORD CAR_COUNT DUP(0)
carTouch DWORD CAR_COUNT DUP(0)
carColors BYTE 8Ch,89h,8Ah,8Eh,8Dh
finishOrder DWORD CAR_COUNT DUP(0)
finishedCount DWORD 0

; Each lap has its own random items on the shared track.
itemX DWORD MAX_ITEMS DUP(0)
itemDist DWORD MAX_ITEMS DUP(0)
itemKind BYTE MAX_ITEMS DUP(0) ; 0 = already collected
itemCount DWORD 0
slotUsed BYTE 24 DUP(0)
genLap DWORD 0
genIndex DWORD 0
itemsPerLap DWORD 0

; Scratch variables for earliest arrival within a frame.
bestCar SDWORD -1
bestNum DWORD 0
bestDen DWORD 1

; Rendering: base = static scenery; currentFrame = new screen; previous = displayed.
; Each WORD contains a character (low byte) and its color (high byte).
baseFrame WORD CELL_COUNT DUP(0)
currentFrame WORD CELL_COUNT DUP(0)
previousFrame WORD CELL_COUNT DUP(0FFFFh)
lastColor DWORD 0FFFFFFFFh
numberBuffer BYTE 12 DUP(0)
countdownValue DWORD 0
hudPlayer BYTE "DRIVER: ",0
hudLevel BYTE "LEVEL: ",0
hudLap BYTE "LAP: ",0
hudSlash BYTE "/3",0
hudScore BYTE "SCORE: ",0
hudSpeed BYTE "SPEED: ",0
hudPos BYTE "POS: ",0
hudBoost BYTE "BOOST",0
hudSlow BYTE "SLOW",0
hudNormal BYTE "READY",0
hudHelp BYTE "A/D STEER  W/S SPEED  P PAUSE  X QUIT   $ COIN  # BARRIER  + BOOST  S SHIELD  U MAGNET",0
hudShield BYTE "SHIELD: ",0
hudMagnet BYTE "MAGNET: ",0
hudOn BYTE "ON",0
hudOff BYTE "OFF",0
hudTime BYTE "TIME(s): ",0
hudProgress BYTE "RACE: ",0
finishLabel BYTE "F I N I S H !",0
finishPos BYTE "POSITION: ",0
countLabel BYTE "GET READY",0
pauseTitle BYTE "RACE PAUSED",0
pauseResume BYTE "[1] / P  Resume",0
pauseQuit BYTE "[2] / X  Quit to menu",0

.code
main PROC
    call Randomize
    call LoadHighScore
menuLoop:
    StopEffect
    call StartScreen
    cmp al,'2'
    je showHelp
    cmp al,'3'
    je exitProgram
    call NameScreen
newRace:
    mov currentLevel,1
    mov gameScore,0
levelLoop:
    call InitLevel
    call BuildTrack
    call Countdown
    call RaceLoop
    cmp eax,0
    je menuLoop
    call AddFinishBonus
    call ShowFinish
    call SaveHighScore
    call ResultScreen
    cmp al,'2'
    je newRace
    cmp al,'1'
    jne menuLoop
    mov currentLevel,2
    jmp levelLoop
showHelp:
    call InstructionsScreen
    jmp menuLoop
exitProgram:
    StopEffect
    mov eax,white
    call SetTextColor
    call Clrscr
    exit
main ENDP

; ---------------------- Screens and file handling ----------------------
PrintTitle PROC
    mov eax,lightCyan
    call SetTextColor
    call Clrscr
    mov edx,OFFSET menuTitle
    call WriteString
    mov eax,white
    call SetTextColor
    ret
PrintTitle ENDP

StartScreen PROC
    call PrintTitle
    mov edx,OFFSET bestLabel
    call WriteString
    mov eax,highScore
    call WriteDec
    mov edx,OFFSET byLabel
    call WriteString
    mov edx,OFFSET highName
    cmp BYTE PTR [edx],0
    jne showName
    mov edx,OFFSET emptyName
showName:
    call WriteString
    mov edx,OFFSET menuChoices
    call WriteString
readChoice:
    call ReadChar
    cmp al,'1'
    je done
    cmp al,'2'
    je done
    cmp al,'3'
    jne readChoice
done:
    ret
StartScreen ENDP

InstructionsScreen PROC
    call PrintTitle
    mov edx,OFFSET helpText
    call WriteString
    call ReadChar
    ret
InstructionsScreen ENDP

NameScreen PROC USES esi edi ecx
    call PrintTitle
    mov edx,OFFSET namePrompt
    call WriteString
    mov edx,OFFSET playerName
    mov ecx,31
    call ReadString
    cmp eax,0
    jne done
    mov esi,OFFSET defaultName
    mov edi,OFFSET playerName
    mov ecx,SIZEOF defaultName
    cld
    rep movsb
done:
    ret
NameScreen ENDP

; Invalid, missing or incomplete records are treated as a fresh score.
LoadHighScore PROC USES esi edi ecx
    ;USES operator automatically generates PUSH and POP instructions to preserve register states.
    mov edx,OFFSET scoreFile
    call OpenInputFile
    cmp eax,INVALID_HANDLE_VALUE
    je done
    mov fileHandle,eax
    mov edx,OFFSET fileRecord
    mov ecx,SIZEOF fileRecord
    call ReadFromFile
    jc closeBad
    cmp eax,SIZEOF fileRecord
    jne closeBad
    mov eax,DWORD PTR fileRecord
    mov highScore,eax
    mov esi,OFFSET fileRecord+4
    mov edi,OFFSET highName
    mov ecx,32
    cld
    rep movsb
    mov highName[31],0
closeBad:
    mov eax,fileHandle
    call CloseFile
done:
    ret
LoadHighScore ENDP

SaveHighScore PROC USES esi edi ecx
    mov eax,gameScore
    cmp eax,highScore
    jbe done
    mov highScore,eax
    mov DWORD PTR fileRecord,eax
    mov esi,OFFSET playerName
    mov edi,OFFSET highName
    mov ecx,32
    cld
    rep movsb
    mov esi,OFFSET highName
    mov edi,OFFSET fileRecord+4
    mov ecx,32
    rep movsb
    mov edx,OFFSET scoreFile
    call CreateOutputFile
    cmp eax,INVALID_HANDLE_VALUE
    je done
    mov fileHandle,eax
    mov edx,OFFSET fileRecord
    mov ecx,SIZEOF fileRecord
    call WriteToFile
    mov eax,fileHandle
    call CloseFile
done:
    ret
SaveHighScore ENDP

; EDX = label, EAX = number. Print one result line.
PrintStat PROC
    push eax
    call WriteString
    pop eax
    call WriteDec
    call Crlf
    ret
PrintStat ENDP

ResultScreen PROC USES esi
    call PrintTitle
    mov edx,OFFSET resultTitle
    call WriteString
    mov edx,OFFSET resPlayer
    call WriteString
    mov edx,OFFSET playerName
    call WriteString
    call Crlf
    mov edx,OFFSET resLevel
    mov eax,currentLevel
    call PrintStat
    mov edx,OFFSET resRank
    call WriteString
    mov eax,playerRank
    call WriteDec
    mov edx,OFFSET resOf
    call WriteString
    call Crlf
    mov edx,OFFSET resScore
    mov eax,gameScore
    call PrintStat
    mov edx,OFFSET resCoins
    mov eax,coinsCollected
    call PrintStat
    mov edx,OFFSET resPenalty
    mov eax,penaltyPoints
    call PrintStat
    mov edx,OFFSET resCollisions
    mov eax,collisionCount
    call PrintStat
    mov edx,OFFSET resObstacles
    mov eax,obstacleHits
    call PrintStat
    mov edx,OFFSET resBoundary
    mov eax,boundaryHits
    call PrintStat
    mov edx,OFFSET resBest
    mov eax,highScore
    call PrintStat
    ; Keep the bonus statistics on one line to fit the console.
    mov edx,OFFSET resTime
    call WriteString
    call RaceSeconds
    call WriteDec
    mov edx,OFFSET resShield
    call WriteString
    mov eax,shieldBlocks
    call WriteDec
    mov edx,OFFSET resMagnet
    call WriteString
    mov eax,magnetCoins
    call WriteDec
    call Crlf
    mov edx,OFFSET resOrder
    call WriteString
    xor esi,esi
orderLoop:
    mov edx,OFFSET resIndent
    call WriteString
    lea eax,[esi+1]
    call WriteDec
    mov edx,OFFSET resDot
    call WriteString
    mov eax,finishOrder[esi*4]
    mov edx,carNames[eax*4]
    call WriteString
    call Crlf
    inc esi
    cmp esi,CAR_COUNT
    jb orderLoop
    cmp currentLevel,1
    jne noNext
    mov edx,OFFSET resNext
    call WriteString
noNext:
    mov edx,OFFSET resChoices
    call WriteString
readChoice:
    call ReadChar
    cmp al,'2'
    je done
    cmp al,'3'
    je done
    cmp al,'1'
    jne readChoice
    cmp currentLevel,1
    jne readChoice
done:
    ret
ResultScreen ENDP

; ---------------------- Level setup ----------------------
InitLevel PROC USES eax ebx ecx esi
    mov roadWidth,44
    mov coinCount,8
    mov rockCount,3
    mov laneChanges,0
    cmp currentLevel,1
    je settingsReady
    mov roadWidth,32
    mov coinCount,14
    mov rockCount,6
    mov laneChanges,1
settingsReady:
    mov eax,SCREEN_W
    sub eax,roadWidth
    shr eax,1
    mov roadLeft,eax
    add eax,roadWidth
    dec eax
    mov roadRight,eax
    ; Centers: 43,51,59,67,75 or 47,53,59,65,71.
    mov ebx,8
    mov eax,roadLeft
    add eax,5
    cmp currentLevel,1
    je centersReady
    mov ebx,6
    sub eax,2
centersReady:
    xor esi,esi
initCars:
    mov laneCenters[esi*4],eax
    mov carX[esi*4],eax
    mov carLane[esi*4],esi
    mov carDist[esi*4],0
    mov oldDist[esi*4],0
    mov carBoost[esi*4],0
    mov carSlow[esi*4],0
    mov carDone[esi*4],0
    mov carTouch[esi*4],0
    mov finishOrder[esi*4],0
    add eax,ebx
    inc esi
    cmp esi,CAR_COUNT
    jb initCars
    mov baseSpeed[0],4
    mov completedLaps,0
    mov coinsCollected,0
    mov penaltyPoints,0
    mov collisionCount,0
    mov obstacleHits,0
    mov boundaryHits,0
    mov playerRank,0
    mov shieldActive,0
    mov magnetTime,0
    mov shieldBlocks,0
    mov magnetCoins,0
    mov raceTicks,0
    mov finishedCount,0
    mov countdownValue,0
    call GenerateItems
    ret
InitLevel ENDP

GenerateItems PROC USES eax ebx ecx edx esi edi
    mov eax,coinCount
    add eax,rockCount
    add eax,boostCount
    add eax,2                   ; one shield and one magnet per lap
    mov itemsPerLap,eax
    mov itemCount,0
    mov genLap,0
lapLoop:
    mov edi,OFFSET slotUsed
    mov ecx,LENGTHOF slotUsed
    xor eax,eax
    cld
    rep stosb
    mov genIndex,0
itemLoop:
    mov esi,itemCount
    ; Choose a random unused longitudinal slot; prevents overlapping items.
chooseSlot:
    mov eax,LENGTHOF slotUsed
    call RandomRange
    cmp slotUsed[eax],0
    jne chooseSlot
    mov slotUsed[eax],1
    imul eax,12                 ; 24 slots fit inside a 320-unit lap
    add eax,22
    mov ebx,eax
    mov eax,5
    call RandomRange
    add ebx,eax
    mov eax,genLap
    imul eax,LAP_LEN
    add ebx,eax
    mov itemDist[esi*4],ebx
    mov eax,roadWidth
    sub eax,4
    call RandomRange
    add eax,roadLeft
    add eax,2
    mov itemX[esi*4],eax
    mov eax,genIndex
    cmp eax,coinCount
    jb setCoin
    mov ebx,coinCount
    add ebx,rockCount
    cmp eax,ebx
    jb setRock
    add ebx,boostCount
    cmp eax,ebx
    jb setBoost
    je setShield
    mov itemKind[esi],MAGNET_KIND
    jmp itemReady
setShield:
    mov itemKind[esi],SHIELD_KIND
    jmp itemReady
setBoost:
    mov itemKind[esi],BOOST_KIND
    jmp itemReady
setCoin:
    mov itemKind[esi],COIN_KIND
    jmp itemReady
setRock:
    mov itemKind[esi],ROCK_KIND
itemReady:
    inc itemCount
    inc genIndex
    mov eax,genIndex
    cmp eax,itemsPerLap
    jb itemLoop
    inc genLap
    cmp genLap,3
    jb lapLoop
    ret
GenerateItems ENDP

; ---------------------- Race loop and input ----------------------
Countdown PROC USES eax
    mov eax,white
    call SetTextColor
    call Clrscr
    call InvalidateFrame
    mov countdownValue,3
countLoop:
    call DrawRaceFrame
    PlayEffect countdownSound
    mov eax,1000
    call Delay
    dec countdownValue
    jnz countLoop
    PlayEffect startSound
    ret
Countdown ENDP

; EAX = 0 for quit, 1 for completed race.
RaceLoop PROC
    call DrawRaceFrame
raceTick:
    call ReadKey
    jz noInput
    or al,20h
    cmp al,'x'
    je quitRace
    cmp al,'p'
    je pauseRace
    call HandleSteering
noInput:
    call TickRace
    cmp carDone[0],1
    je finishRemaining
    call DrawRaceFrame
    mov eax,FRAME_MS
    call Delay
    jmp raceTick
pauseRace:
    call PauseScreen
    cmp eax,0
    je quitRace
    call DrawRaceFrame
    jmp raceTick
finishRemaining:
    ; Continue the other racers without a delay to obtain the actual full order.
    cmp finishedCount,CAR_COUNT
    je completed
    call TickRace
    jmp finishRemaining
completed:
    mov eax,1
    ret
quitRace:
    xor eax,eax
    ret
RaceLoop ENDP

; AL = lower-case key from ReadKey. W/S are optional speed controls.
HandleSteering PROC USES eax edi
    xor edi,edi
    cmp al,'a'
    je steerLeft
    cmp al,'d'
    je steerRight
    cmp al,'w'
    je faster
    cmp al,'s'
    je slower
    ret
steerLeft:
    sub carX[0],2
    jmp checkEdge
steerRight:
    add carX[0],2
checkEdge:
    call ClampCar
    ret
faster:
    cmp baseSpeed[0],7
    jae done
    inc baseSpeed[0]
    ret
slower:
    cmp baseSpeed[0],2
    jbe done
    dec baseSpeed[0]
done:
    ret
HandleSteering ENDP

; EDI = car index. Keep its three-column sprite off the track boundary.
ClampCar PROC USES eax
    mov eax,roadLeft
    add eax,2
    cmp carX[edi*4],eax
    jl hitEdge
    mov eax,roadRight
    sub eax,2
    cmp carX[edi*4],eax
    jg hitEdge
    ret
hitEdge:
    mov carX[edi*4],eax
    cmp edi,0
    jne slowRival
    inc boundaryHits
    mov eax,5
    call ApplyPlayerHit
    ret
slowRival:
    mov carSlow[edi*4],SLOW_TICKS
    ret
ClampCar ENDP

TickRace PROC
    ; Count only active gameplay, not countdown, pause or rival-only finish.
    cmp carDone[0],0
    jne updateCars
    inc raceTicks
    cmp magnetTime,0
    je updateCars
    dec magnetTime
updateCars:
    call ChangeLanes
    call MoveCars
    call CheckItems
    call CheckCarCollisions
    call CountLaps
    call RecordFinishes
    ret
TickRace ENDP

; Level 2: occasionally try a neighboring lane. Reject unsafe lane changes.
ChangeLanes PROC USES eax ebx ecx edx esi edi
    cmp laneChanges,0
    je done
    mov edi,1
carLoop:
    cmp carDone[edi*4],0
    jne nextCar
    mov eax,20
    call RandomRange
    cmp eax,0
    jne nextCar
    mov eax,2
    call RandomRange
    mov ebx,carLane[edi*4]
    cmp eax,0
    jne tryRight
    dec ebx
    jmp checkLane
tryRight:
    inc ebx
checkLane:
    cmp ebx,4
    ja nextCar                 ; also rejects -1
    mov ecx,laneCenters[ebx*4]
    ; Test the entire sideways path plus a two-column safety margin.
    xor esi,esi
checkOthers:
    cmp esi,edi
    je nextOther
    cmp carDone[esi*4],0
    jne nextOther
    mov eax,carDist[esi*4]
    sub eax,carDist[edi*4]
    jns distanceAbs
    neg eax
distanceAbs:
    cmp eax,18
    ja nextOther
    mov eax,carX[edi*4]
    mov edx,ecx
    cmp eax,edx
    jbe sortedX
    xchg eax,edx
sortedX:
    sub eax,2
    add edx,2
    cmp carX[esi*4],eax
    jl nextOther
    cmp carX[esi*4],edx
    jle nextCar
nextOther:
    inc esi
    cmp esi,CAR_COUNT
    jb checkOthers
    mov carX[edi*4],ecx
    mov carLane[edi*4],ebx
    call ClampCar
nextCar:
    inc edi
    cmp edi,CAR_COUNT
    jb carLoop
done:
    ret
ChangeLanes ENDP

; EDI = car index, EAX = current speed, minimum one unit per tick.
EffectiveSpeed PROC
    mov eax,baseSpeed[edi*4]
    cmp carBoost[edi*4],0
    je noBoost
    add eax,2
noBoost:
    cmp carSlow[edi*4],0
    je minCheck
    sub eax,2
minCheck:
    cmp eax,1
    jge done
    mov eax,1
done:
    ret
EffectiveSpeed ENDP

MoveCars PROC USES eax ebx ecx edx esi edi
    xor edi,edi
saveOld:
    mov eax,carDist[edi*4]
    mov oldDist[edi*4],eax
    inc edi
    cmp edi,CAR_COUNT
    jb saveOld
    xor edi,edi
moveLoop:
    cmp carDone[edi*4],0
    jne nextCar
    call EffectiveSpeed
    add eax,oldDist[edi*4]
    ; Rivals in the same lane follow each other rather than overlap.
    cmp edi,0
    je storeDistance
    mov esi,1
followLoop:
    cmp esi,edi
    je nextRival
    cmp carDone[esi*4],0
    jne nextRival
    mov ebx,carX[esi*4]
    sub ebx,carX[edi*4]
    jns xAbs
    neg ebx
xAbs:
    cmp ebx,2
    ja nextRival
    mov ebx,oldDist[esi*4]
    cmp ebx,oldDist[edi*4]
    jbe nextRival
    cmp ebx,8
    jb stopAtOld
    sub ebx,8
    cmp ebx,oldDist[edi*4]
    jae limitReady
stopAtOld:
    mov ebx,oldDist[edi*4]
limitReady:
    cmp eax,ebx
    jbe nextRival
    mov eax,ebx
nextRival:
    inc esi
    cmp esi,CAR_COUNT
    jb followLoop
storeDistance:
    mov carDist[edi*4],eax
    cmp carBoost[edi*4],0
    je noBoostTick
    dec carBoost[edi*4]
noBoostTick:
    cmp carSlow[edi*4],0
    je nextCar
    dec carSlow[edi*4]
nextCar:
    inc edi
    cmp edi,CAR_COUNT
    jb moveLoop
    ret
MoveCars ENDP

; ---------------------- Items, collisions and ranking ----------------------
; EAX = penalty. Never let the score fall below zero.
ApplyPenalty PROC USES eax
    add penaltyPoints,eax
    cmp gameScore,eax
    jb zeroScore
    sub gameScore,eax
    ret
zeroScore:
    mov gameScore,0
    ret
ApplyPenalty ENDP

; EAX = crash penalty. Shield absorbs one hit, including its slowdown.
ApplyPlayerHit PROC
    cmp shieldActive,0
    je unprotected
    mov shieldActive,0
    inc shieldBlocks
    PlayEffect shieldSound
    ret
unprotected:
    mov carSlow[0],SLOW_TICKS
    call ApplyPenalty
    cmp eax,5                  ; boundary penalty is 5
    je boundaryEffect
    PlayEffect crashSound
    ret
boundaryEffect:
    PlayEffect boundarySound
    ret
ApplyPlayerHit ENDP

; ESI = item, EDI = car. EAX = 1 if the car crossed this item this tick.
; Swept-distance check means fast cars cannot skip over an item.
ItemHit PROC USES ebx
    mov eax,itemDist[esi*4]
    cmp eax,oldDist[edi*4]
    jbe miss
    cmp eax,carDist[edi*4]
    ja miss
    mov eax,carX[edi*4]
    sub eax,itemX[esi*4]
    jns xAbs
    neg eax
xAbs:
    mov ebx,1
    cmp itemKind[esi],ROCK_KIND
    jne magnetCheck
    mov ebx,2
    jmp widthReady
magnetCheck:
    cmp edi,0
    jne widthReady
    cmp itemKind[esi],COIN_KIND
    jne widthReady
    cmp magnetTime,0
    je widthReady
    mov ebx,6                  ; magnet extends coin pickup to six columns
widthReady:
    cmp eax,ebx
    ja miss
    mov eax,1
    ret
miss:
    xor eax,eax
    ret
ItemHit ENDP

CheckItems PROC USES eax ebx ecx edx esi edi
    xor esi,esi
itemLoop:
    cmp esi,itemCount
    jae done
    cmp itemKind[esi],COIN_KIND
    je checkCoin
    cmp itemKind[esi],ROCK_KIND
    je checkRock
    cmp itemKind[esi],BOOST_KIND
    je checkBooster
    cmp itemKind[esi],SHIELD_KIND
    je checkPowerup
    cmp itemKind[esi],MAGNET_KIND
    je checkPowerup
    jmp nextItem
checkPowerup:
    xor edi,edi                ; bonus powerups are player-only
    call ItemHit
    test eax,eax
    jz nextItem
    cmp itemKind[esi],SHIELD_KIND
    jne activateMagnet
    mov shieldActive,1         ; does not stack
    PlayEffect shieldSound
    jmp removePowerup
activateMagnet:
    mov magnetTime,MAGNET_TICKS ; refresh duration
    PlayEffect magnetSound
removePowerup:
    mov itemKind[esi],0
    jmp nextItem
checkCoin:
    xor edi,edi
    call ItemHit
    test eax,eax
    jz nextItem
    mov itemKind[esi],0
    inc coinsCollected
    add gameScore,10
    PlayEffect coinSound
    ; Count only extra coins collected outside ordinary pickup range.
    cmp magnetTime,0
    je nextItem
    mov eax,carX[0]
    sub eax,itemX[esi*4]
    jns coinDistance
    neg eax
coinDistance:
    cmp eax,1
    jbe nextItem
    inc magnetCoins
    jmp nextItem
checkRock:
    xor edi,edi
rockLoop:
    call ItemHit
    test eax,eax
    jz nextRockCar
    cmp edi,0
    jne slowRockRival
    inc obstacleHits
    mov eax,10
    call ApplyPlayerHit
    jmp nextRockCar
slowRockRival:
    mov carSlow[edi*4],SLOW_TICKS
nextRockCar:
    inc edi
    cmp edi,CAR_COUNT
    jb rockLoop
    jmp nextItem
checkBooster:
    ; For a shared booster, compare the fraction of this tick at arrival.
    ; fraction = (item distance - old distance) / distance moved.
    mov bestCar,-1
    xor edi,edi
boostLoop:
    call ItemHit
    test eax,eax
    jz nextBoostCar
    mov eax,itemDist[esi*4]
    sub eax,oldDist[edi*4]
    mov ecx,carDist[edi*4]
    sub ecx,oldDist[edi*4]
    cmp bestCar,-1
    je newWinner
    mov ebx,eax
    imul ebx,bestDen
    mov edx,bestNum
    imul edx,ecx
    cmp ebx,edx
    jae nextBoostCar
newWinner:
    mov bestCar,edi
    mov bestNum,eax
    mov bestDen,ecx
nextBoostCar:
    inc edi
    cmp edi,CAR_COUNT
    jb boostLoop
    cmp bestCar,-1
    je nextItem
    mov edi,bestCar
    mov carBoost[edi*4],BOOST_TICKS
    mov itemKind[esi],0
    cmp edi,0                  ; play only for the player
    jne nextItem
    PlayEffect boostSound
nextItem:
    inc esi
    jmp itemLoop
done:
    ret
CheckItems ENDP

CheckCarCollisions PROC USES eax ebx edi
    cmp carDone[0],0
    jne done
    mov edi,1
carLoop:
    cmp carDone[edi*4],0
    jne clearTouch
    mov eax,carX[edi*4]
    sub eax,carX[0]
    jns xAbs
    neg eax
xAbs:
    cmp eax,2
    ja clearTouch
    mov eax,carDist[edi*4]
    sub eax,carDist[0]
    mov ebx,oldDist[edi*4]
    sub ebx,oldDist[0]
    ; Detect either close contact or a car crossing the player's distance.
    cmp eax,6
    jg ahead
    cmp eax,-6
    jge contact
    cmp ebx,0
    jge contact
    jmp clearTouch
ahead:
    cmp ebx,0
    jle contact
    jmp clearTouch
contact:
    cmp carTouch[edi*4],1
    je nextCar
    mov carTouch[edi*4],1
    inc collisionCount
    mov carSlow[edi*4],SLOW_TICKS
    mov eax,15
    call ApplyPlayerHit
    jmp nextCar
clearTouch:
    mov carTouch[edi*4],0
nextCar:
    inc edi
    cmp edi,CAR_COUNT
    jb carLoop
done:
    ret
CheckCarCollisions ENDP

CountLaps PROC USES eax ebx edx
    mov eax,carDist[0]
    xor edx,edx
    mov ebx,LAP_LEN
    div ebx
    cmp eax,3
    jbe compareLap
    mov eax,3
compareLap:
    cmp eax,completedLaps
    jbe done
    mov completedLaps,eax
    add gameScore,50
    PlayEffect lapSound
done:
    ret
CountLaps ENDP

; Record cars in the order they cross the finish line. For cars finishing
; in the same tick, compare their fractional arrival times.
RecordFinishes PROC USES eax ebx ecx edx edi
findNext:
    mov bestCar,-1
    xor edi,edi
scanCars:
    cmp carDone[edi*4],0
    jne nextCar
    cmp carDist[edi*4],RACE_LEN
    jb nextCar
    mov eax,RACE_LEN
    sub eax,oldDist[edi*4]
    mov ecx,carDist[edi*4]
    sub ecx,oldDist[edi*4]
    cmp bestCar,-1
    je betterCar
    mov ebx,eax
    imul ebx,bestDen
    mov edx,bestNum
    imul edx,ecx
    cmp ebx,edx
    jae nextCar
betterCar:
    mov bestCar,edi
    mov bestNum,eax
    mov bestDen,ecx
nextCar:
    inc edi
    cmp edi,CAR_COUNT
    jb scanCars
    cmp bestCar,-1
    je done
    mov edi,bestCar
    mov carDone[edi*4],1
    mov carDist[edi*4],RACE_LEN
    mov eax,finishedCount
    mov finishOrder[eax*4],edi
    inc finishedCount
    cmp edi,0
    jne findNext
    mov eax,finishedCount
    mov playerRank,eax
    jmp findNext
done:
    ret
RecordFinishes ENDP

AddFinishBonus PROC USES eax
    mov eax,playerRank
    dec eax
    mov eax,rankBonus[eax*4]
    add gameScore,eax
    ret
AddFinishBonus ENDP

; ---------------------- Console rendering ----------------------
; PutCell: EAX = x, EDX = y, BX = character/color pair.
PutCell PROC USES edi
    cmp eax,SCREEN_W
    jae done
    cmp edx,SCREEN_H
    jae done
    imul edi,edx,SCREEN_W
    add edi,eax
    mov currentFrame[edi*2],bx
done:
    ret
PutCell ENDP

; PutText: EAX = x, EDX = y, ESI = string, BH = color.
PutText PROC USES eax ebx esi
nextChar:
    mov bl,[esi]
    cmp bl,0
    je done
    call PutCell
    inc eax
    inc esi
    jmp nextChar
done:
    ret
PutText ENDP

; PutNumber: EAX = x, EDX = y, ECX = unsigned value, BH = color.
PutNumber PROC USES eax ecx edx esi
    push eax
    push edx
    mov eax,ecx
    mov esi,OFFSET numberBuffer+11
    mov BYTE PTR [esi],0
    mov ecx,10
convertLoop:
    xor edx,edx
    div ecx
    add dl,'0'
    dec esi
    mov [esi],dl
    test eax,eax
    jnz convertLoop
    pop edx
    pop eax
    call PutText
    ret
PutNumber ENDP

; Build the unchanging scene once per level.
BuildTrack PROC USES eax ebx ecx edx esi edi
    mov edi,OFFSET currentFrame
    mov ecx,CELL_COUNT
    mov ax,0720h
    cld
    rep stosw
    mov edx,3
rowLoop:
    xor eax,eax
columnLoop:
    mov bx,2A2Eh              ; green grass
    cmp currentLevel,1
    je grassReady
    mov bx,6E2Eh              ; sandy background
grassReady:
    cmp eax,roadLeft
    jb scenery
    cmp eax,roadRight
    ja scenery
    mov bx,8720h              ; dark gray road
    cmp eax,roadLeft
    je edgeCell
    cmp eax,roadRight
    je edgeCell
    jmp drawCell
edgeCell:
    mov bx,8FBAh              ; vertical double-line boundary
    jmp drawCell
scenery:
    ; Mix x/y to scatter scenery rather than producing diagonal stripes.
    mov ecx,eax
    imul ecx,37
    xor ecx,edx
    imul ecx,53
    xor ecx,edx
    and ecx,63
    cmp ecx,0
    je sceneryPlant
    cmp ecx,14
    jb drawCell
    mov bl,32                 ; sparse ground texture
    jmp drawCell
sceneryPlant:
    mov bx,20DFh              ; dark tree canopy on grass
    cmp currentLevel,1
    je drawCell
    mov bx,6259h              ; green cactus on sand
drawCell:
    call PutCell
    inc eax
    cmp eax,SCREEN_W
    jb columnLoop
    inc edx
    cmp edx,28
    jb rowLoop
    mov eax,2
    mov edx,28
    mov esi,OFFSET hudHelp
    mov bh,0Bh
    call PutText
    mov esi,OFFSET currentFrame
    mov edi,OFFSET baseFrame
    mov ecx,CELL_COUNT
    rep movsw
    ret
BuildTrack ENDP

InvalidateFrame PROC USES eax ecx edi
    mov edi,OFFSET previousFrame
    mov ecx,CELL_COUNT
    mov ax,0FFFFh
    cld
    rep stosw
    mov lastColor,0FFFFFFFFh
    ret
InvalidateFrame ENDP

; Convert EAX = world distance to EDX = screen row relative to the player.
; Signed division is needed for cars behind the player.
WorldToRow PROC USES eax ecx
    sub eax,carDist[0]
    cdq
    mov ecx,4
    idiv ecx
    mov edx,PLAYER_ROW
    sub edx,eax
    ret
WorldToRow ENDP

DrawLaneMarks PROC USES eax ebx ecx edx esi edi
    mov edx,3
rowLoop:
    ; Animate the dashed lane marks according to the player's movement.
    mov eax,carDist[0]
    shr eax,2
    sub eax,edx
    and eax,3
    cmp eax,2
    jae nextRow
    xor esi,esi
laneLoop:
    mov eax,laneCenters[esi*4]
    add eax,laneCenters[esi*4+4]
    shr eax,1
    mov bx,877Ch
    call PutCell
    inc esi
    cmp esi,4
    jb laneLoop
nextRow:
    inc edx
    cmp edx,28
    jb rowLoop
    ret
DrawLaneMarks ENDP

DrawFinishLines PROC USES eax ebx edx esi
    xor esi,esi
lineLoop:
    mov eax,esi
    imul eax,LAP_LEN
    call WorldToRow
    cmp edx,4
    jb nextLine
    cmp edx,27
    ja nextLine
    mov eax,roadLeft
    inc eax
lineCell:
    mov bx,0F20h
    test eax,1
    jz firstCell
    mov bx,0FDBh
firstCell:
    call PutCell
    dec edx
    mov bx,0FDBh
    test eax,1
    jz secondCell
    mov bx,0F20h
secondCell:
    call PutCell
    inc edx
    inc eax
    cmp eax,roadRight
    jb lineCell
nextLine:
    inc esi
    cmp esi,3
    jbe lineLoop
    ret
DrawFinishLines ENDP

DrawItems PROC USES eax ebx edx esi
    xor esi,esi
itemLoop:
    cmp esi,itemCount
    jae done
    cmp itemKind[esi],0
    je nextItem
    mov eax,itemDist[esi*4]
    call WorldToRow
    cmp edx,3
    jb nextItem
    cmp edx,27
    ja nextItem
    mov eax,itemX[esi*4]
    cmp itemKind[esi],COIN_KIND
    je drawCoin
    cmp itemKind[esi],BOOST_KIND
    je drawBoost
    cmp itemKind[esi],SHIELD_KIND
    je drawShield
    cmp itemKind[esi],MAGNET_KIND
    je drawMagnet
    mov bx,8623h              ; three-character barrier
    dec eax
    call PutCell
    inc eax
    call PutCell
    inc eax
    call PutCell
    jmp nextItem
drawCoin:
    mov bx,8E24h
    call PutCell
    jmp nextItem
drawBoost:
    mov bx,8B2Bh
    call PutCell
    jmp nextItem
drawShield:
    mov bx,8A53h             ; green S
    call PutCell
    jmp nextItem
drawMagnet:
    mov bx,8A55h             ; green U
    call PutCell
nextItem:
    inc esi
    jmp itemLoop
done:
    ret
DrawItems ENDP

; EDI = car index. Draw a 3 x 2 character car, with wheels and windshield.
DrawCar PROC USES eax ebx edx
    cmp carDone[edi*4],0
    jne done
    mov eax,carDist[edi*4]
    call WorldToRow
    cmp edx,4
    jb done
    cmp edx,27
    ja done
    mov eax,carX[edi*4]
    dec eax
    mov bx,80DBh
    call PutCell
    inc eax
    mov bh,carColors[edi]
    mov bl,219
    call PutCell
    inc eax
    mov bx,80DBh
    call PutCell
    dec edx
    sub eax,2
    mov bh,carColors[edi]
    mov bl,219
    call PutCell
    inc eax
    mov bl,178
    ; Make the player windshield green while shielded, purple with magnet.
    cmp edi,0
    jne drawWindow
    cmp shieldActive,0
    je magnetWindow
    mov bh,8Ah
    jmp drawWindow
magnetWindow:
    cmp magnetTime,0
    je drawWindow
    mov bh,8Dh
drawWindow:
    call PutCell
    mov bh,carColors[edi]
    inc eax
    mov bl,219
    call PutCell
done:
    ret
DrawCar ENDP

; EAX = live player position: rivals with greater progress are ahead.
LivePosition PROC USES ecx edi
    cmp carDone[0],0
    je racing
    mov eax,playerRank         ; final position remains correct on finish screen
    ret
racing:
    mov eax,1
    mov edi,1
rankLoop:
    mov ecx,carDist[edi*4]
    cmp ecx,carDist[0]
    jbe nextCar
    inc eax
nextCar:
    inc edi
    cmp edi,CAR_COUNT
    jb rankLoop
    ret
LivePosition ENDP

DrawHUD PROC USES eax ebx ecx edx esi edi
    xor edx,edx
    mov bh,0Fh
    mov eax,2
    mov esi,OFFSET hudPlayer
    call PutText
    mov eax,10
    mov esi,OFFSET playerName
    call PutText
    mov eax,44
    mov esi,OFFSET hudLevel
    call PutText
    mov eax,51
    mov ecx,currentLevel
    call PutNumber
    mov eax,57
    mov esi,OFFSET hudLap
    call PutText
    mov eax,62
    mov ecx,completedLaps
    call PutNumber
    mov eax,63
    mov esi,OFFSET hudSlash
    call PutText
    mov eax,70
    mov esi,OFFSET hudScore
    call PutText
    mov eax,77
    mov ecx,gameScore
    call PutNumber
    mov edx,1
    mov eax,2
    mov esi,OFFSET hudSpeed
    call PutText
    xor edi,edi
    call EffectiveSpeed
    mov ecx,eax
    mov eax,9
    call PutNumber
    mov eax,20
    mov esi,OFFSET hudPos
    call PutText
    call LivePosition
    mov ecx,eax
    mov eax,25
    call PutNumber
    mov eax,44
    mov esi,OFFSET hudNormal
    mov bh,07h
    cmp carBoost[0],0
    je checkSlow
    mov esi,OFFSET hudBoost
    mov bh,0Bh
    jmp statusReady
checkSlow:
    cmp carSlow[0],0
    je statusReady
    mov esi,OFFSET hudSlow
    mov bh,0Ch
statusReady:
    call PutText
    call DrawBonusHUD
    ret
DrawHUD ENDP

; Convert the active race ticks to elapsed seconds (estimated simulation time).
RaceSeconds PROC USES edx ecx
    mov eax,raceTicks
    imul eax,FRAME_MS
    xor edx,edx
    mov ecx,1000
    div ecx
    ret
RaceSeconds ENDP

DrawBonusHUD PROC USES eax ebx ecx edx esi
    mov edx,2
    mov eax,2
    mov bh,0Ah
    mov esi,OFFSET hudShield
    call PutText
    mov eax,10
    mov esi,OFFSET hudOff
    cmp shieldActive,0
    je shieldText
    mov esi,OFFSET hudOn
shieldText:
    call PutText
    mov eax,20
    mov bh,0Ah
    mov esi,OFFSET hudMagnet
    call PutText
    mov eax,28
    mov esi,OFFSET hudOff
    cmp magnetTime,0
    je magnetText
    mov esi,OFFSET hudOn
magnetText:
    call PutText
    mov eax,44
    mov bh,0Fh
    mov esi,OFFSET hudTime
    call PutText
    call RaceSeconds
    mov ecx,eax
    mov eax,53
    call PutNumber
    ; A 20-cell progress bar tracks the full three-lap race.
    mov eax,70
    mov esi,OFFSET hudProgress
    call PutText
    mov eax,carDist[0]
    imul eax,20
    xor edx,edx
    mov ecx,RACE_LEN
    div ecx
    mov ecx,eax
    mov eax,76
    mov edx,2
progressLoop:
    mov bx,08B0h              ; unfilled cell
    cmp ecx,0
    je progressCell
    mov bx,0BDBh              ; filled cell
    dec ecx
progressCell:
    call PutCell
    inc eax
    cmp eax,96
    jb progressLoop
    ret
DrawBonusHUD ENDP

; Short finish celebration before the detailed result screen.
ShowFinish PROC USES eax ebx ecx edx esi
    PlayEffect finishSound
    call DrawRaceFrame
    call OverlayBox
    mov eax,53
    mov edx,12
    mov bh,1Eh
    mov esi,OFFSET finishLabel
    call PutText
    mov eax,53
    mov edx,14
    mov bh,1Fh
    mov esi,OFFSET finishPos
    call PutText
    mov eax,63
    mov ecx,playerRank
    call PutNumber
    call RenderDiff
    mov eax,1000
    call Delay
    ret
ShowFinish ENDP

; Overlay box at x 43..76, y 10..16. No race state is changed.
OverlayBox PROC USES eax ebx edx
    mov edx,10
rowLoop:
    mov eax,43
columnLoop:
    mov bx,1F20h
    cmp edx,10
    je borderCell
    cmp edx,16
    je borderCell
    cmp eax,43
    je borderCell
    cmp eax,76
    jne drawCell
borderCell:
    mov bl,219
drawCell:
    call PutCell
    inc eax
    cmp eax,76
    jbe columnLoop
    inc edx
    cmp edx,16
    jbe rowLoop
    ret
OverlayBox ENDP

DrawRaceFrame PROC USES eax ebx ecx edx esi edi
    mov esi,OFFSET baseFrame
    mov edi,OFFSET currentFrame
    mov ecx,CELL_COUNT
    cld
    rep movsw
    call DrawLaneMarks
    call DrawFinishLines
    call DrawItems
    mov edi,4
carLoop:
    call DrawCar
    dec edi
    jns carLoop
    call DrawHUD
    cmp countdownValue,0
    je presentFrame
    call OverlayBox
    mov eax,55
    mov edx,12
    mov bh,1Fh
    mov esi,OFFSET countLabel
    call PutText
    mov eax,59
    mov edx,14
    mov ecx,countdownValue
    call PutNumber
presentFrame:
    call RenderDiff
    ret
DrawRaceFrame ENDP

PauseScreen PROC USES ebx edx esi
    StopEffect
    call OverlayBox
    mov eax,54
    mov edx,12
    mov bh,1Fh
    mov esi,OFFSET pauseTitle
    call PutText
    mov eax,50
    mov edx,14
    mov esi,OFFSET pauseResume
    call PutText
    mov eax,50
    mov edx,15
    mov esi,OFFSET pauseQuit
    call PutText
    call RenderDiff
pauseInput:
    call ReadChar
    cmp al,'1'
    je resumeRace
    cmp al,'2'
    je quitRace
    or al,20h
    cmp al,'p'
    je resumeRace
    cmp al,'x'
    jne pauseInput
quitRace:
    xor eax,eax
    ret
resumeRace:
    mov eax,1
    ret
PauseScreen ENDP

; Only write cells whose character OR color changed. No Clrscr in race loop.
RenderDiff PROC USES eax ebx ecx edx esi
    xor esi,esi
cellLoop:
    mov ax,currentFrame[esi*2]
    cmp ax,previousFrame[esi*2]
    je nextCell
    mov previousFrame[esi*2],ax
    movzx eax,ah
    cmp eax,lastColor
    je colorReady
    mov lastColor,eax
    call SetTextColor
colorReady:
    mov eax,esi
    xor edx,edx
    mov ecx,SCREEN_W
    div ecx
    mov dh,al
    ; DL already contains the column (remainder).
    call Gotoxy
    mov al,BYTE PTR currentFrame[esi*2]
    call WriteChar
nextCell:
    inc esi
    cmp esi,CELL_COUNT
    jb cellLoop
    ret
RenderDiff ENDP

END main
