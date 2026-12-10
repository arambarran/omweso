# WebOmweso

A Ruby on Rails implementation of Omweso, a two-player strategy board game. Players join a game from separate browsers, arrange their seeds, and take turns sowing and capturing seeds on a shared board.

## Local Setup

- Ruby 3.3.14
- Rails 7.2.3
- SQLite

```bash
bundle config set --local path 'vendor/bundle'
bundle install
bin/rails db:prepare
```

## Start, Stop, and Restart

Run these commands from the project directory after setup.

**Locally:**

```bash
bin/rails server -p 36120
```

Open [localhost:36120](http://localhost:36120). Stop with **Ctrl+C**.

**School server** (campus network or VPN; replace the username and path):

```bash
ssh YOUR_USERNAME@cis3260.socs.uoguelph.ca
cd /path/to/WebOmweso
nohup bin/rails server -b 0.0.0.0 -p 36120 > log/server.log 2>&1 < /dev/null &
```

This keeps running after you disconnect from SSH.

- **Stop the background server:** `kill -TERM "$(cat tmp/pids/server.pid)"`
- **Restart a running server (either machine):** `bin/rails restart` from another terminal in the project directory.
- **Start again after stopping:** rerun the relevant start command above.
- **View school-server output:** `tail -n 50 log/server.log`

## Playing

1. Open the app in two different browsers, or a normal window and a private window.
2. Register or sign in as a different player in each window.
3. Select **New game** to take North. In the other window, select **Join as South**.
4. Arrange seeds when prompted: eight non-negative whole numbers per row, totalling 32 across both rows. The randomly selected starter arranges first.
5. On your turn, enter a pit containing at least two seeds and select **Sow**. Choose **Normal** or **Reverse** when prompted.

Each browser stores the signed-in player in a session cookie, and player seats are saved in the database. Game pages update automatically through Action Cable.
## Deployment

[cis3260.socs.uoguelph.ca:36120](http://cis3260.socs.uoguelph.ca:36120)

Access through the campus network or VPN.

## M3 Design

- [x] Our group's final M3 design (Group 12, Omweso)
- [ ] The other group's final M3 design that we implemented

## Application Model

| Component | Location |
| --- | --- |
| M3 game logic | [`lib/omweso/`](lib/omweso/) |
| Game logic facade | [`MatchController`](lib/omweso/match_controller.rb) |
| Rails loader | [`config/initializers/omweso.rb`](config/initializers/omweso.rb) |
| Saved games and moves | [`GameRecord`](app/models/game_record.rb), [`MoveRecord`](app/models/move_record.rb) |
| Player actions | [`GamesController`](app/controllers/games_controller.rb) |
| Board display | [`GamesHelper#board_text`](app/helpers/games_helper.rb), using the M3 `Presentation` class |
| Player model | ['Player'](app/models/player.rb) |
| Sign in / Registration | ['SessionsController'](app/controllers/sessions_controller), ['PlayersController'](app/controllers/players_contoller) |

Rails stores the player accounts, seat assignments (north_player, south_player), starter, seed arrangements, moves, and direction choices. Each request reconstructs the game through `MatchController`; the board itself is not stored.

For the M4 controller class diagram, show `GameRecord` calling `MatchController#start_game(starter: nil)`. This extends the M3 facade with an optional starter for replay. When the second player joins, Rails calls `start_game` without a starter and saves the randomly selected side in `game_records.starter`. During replay, `GameRecord` passes the saved side to `start_game` before applying arrangements and moves.

Original terminal interface: `ruby omweso.rb`.

## Code Source

Application Model implementation:

- [ ] Our code
- [x] Our implementation team's M3 code (Group 7), used unchanged
- [ ] AI-generated code
