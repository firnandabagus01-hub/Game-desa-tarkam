# TARKAM SORE — AI Team Behavior Roadmap

## Product target
Build a coordinated 3D football match for Android: players act as a team, maintain positional shape, react to the ball and opponents, and remain controllable through both automatic and manual player selection.

## Team behavior rules
- Each side has one primary AI ball challenger at a time. The assigned chaser is selected by estimated arrival time, including horizontal momentum and predicted ball landing position.
- Non-chasing teammates hold useful support lanes, maintain defensive cover, mark threats, or provide passing options. They must not all collapse onto the ball.
- Defenders protect goal-side space and passing lanes; midfielders connect the phases; forwards offer higher and wider attacking lanes.
- A controlled player already in possession keeps control. Otherwise, automatic switching may transfer control to a teammate with a meaningful interception-time advantage.
- Manual switching takes priority for a short interval so automatic selection cannot immediately undo the user's choice.

## Goalkeeper behavior
- Predict the ball position at the save contact frame.
- Catch only when the predicted ball is within hand reach, below the secure height, and within the keeper's safe handling speed.
- Use a dive for reachable but unsafe-to-catch low shots, and a directional parry for high shots.
- Secure possession, hold the ball, and distribute to a suitable teammate through the authored throw release marker.

## Implementation status
- [x] Momentum-aware interception arrival estimates.
- [x] Predicted landing point for low airborne rebounds and second-ball contests.
- [x] Distinct support lanes around the second-ball landing point.
- [x] Role-specific attacking depth, support width, and defensive cover distance for CB/FB/CM/ST plus DF/MF/FW compatibility families.
- [x] Strikers and advanced forwards target a playable run behind the defensive line and choose the clearer attacking channel.
- [x] Restrict AI tackle challenges to the assigned primary chaser.
- [x] Automatic player selection with manual-switch priority.
- [x] Visible control cursor follows the selected player.
- [x] Goalkeeper catch-window decision helper with contact-time and gravity prediction.
- [ ] Expand the five-a-side role set with specialist CDM/CAM/LW/RW variants when the selected formation and roster support them.
- [ ] Improve opponent marking, pressing triggers, defensive line stepping, and recovery runs across full-match scenarios.
- [ ] Add decoy runs, coordinated overlapping support, and richer pass/shot choice under pressure.
- [ ] Expand goalkeeper distribution choice and test catches, spills, rebounds, crosses, and one-on-ones in full match play.
- [ ] Tune difficulty, reaction times, stamina, foul risk, and tactical transitions.
- [ ] Validate all behaviors visually on Android and profile performance on the target device.

## Required validation
- One primary chaser; support players retain distinct lanes and defensive cover.
- Auto switching chooses a relevant player; manual switching remains respected.
- Keeper catches only safe balls and dives/parries unsafe shots appropriately.
- Defenders protect the goal and passing lanes; midfielders provide connections; forwards create space and attacking options.
- Corner rebounds, loose balls, restarts, halftime, and normal open play remain stable.
- Headless regression tests pass before each updated debug APK is provided for visual testing.

## Build policy
Use free tools and assets only. Keep the working branch separate from the open pull request. Debug APKs are for testing; do not create the final APK until implementation and validation are complete.
