# WebOmweso

A Ruby on Rails implementation of Omweso, a two-player strategy board game. Players join a game from separate browsers, arrange their seeds, and take turns sowing and capturing seeds on a shared board.

| Course | Group | Milestone |
| --- | --- | --- |
| CIS\*3260 · Fall 2026 | 12 | M4: Client-Server Design |

## Local Setup

- Ruby 3.3.10
- Rails 7.2.3
- SQLite

```bash
bundle config set --local path 'vendor/bundle'
bundle install
bin/rails db:prepare
bin/rails server -p 36120
```

Open [localhost:36120](http://localhost:36120).

## Playing

1. Open the app in two different browsers, or a normal window and a private window.
2. Select **New game** to take North. In the other window, select **Join as South**.
3. Arrange seeds when prompted: eight non-negative whole numbers per row, totalling 32 across both rows. The randomly selected starter arranges first.
4. On your turn, enter a pit containing at least two seeds and select **Sow**. Choose **Normal** or **Reverse** when prompted.

Each browser keeps its seat in a session cookie; no accounts are required. Game pages update automatically through Action Cable.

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

Rails stores the starter, seed arrangements, moves, and direction choices. Each request reconstructs the game through `MatchController`; the board itself is not stored.

Original terminal interface: `ruby omweso.rb`.

## Code Source

Application Model implementation:

- [ ] Our code
- [x] Our implementation team's M3 code (Group 7), used unchanged
- [ ] AI-generated code
