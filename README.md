# WebOmweso

**CIS*3260 F26 · Group 12**  
Milestone 4: Client-Server Design

A Ruby on Rails implementation of Omweso, a two-player strategy board game. Players join a game from separate browsers, arrange their seeds, and take turns sowing and capturing seeds on a shared board.

## Local Setup

- Ruby 3.3.10
- Rails 7.2.3
- SQLite

```bash
bundle install
bin/rails db:prepare
bin/rails server -p 36120
```

Open [localhost:36120](http://localhost:36120).

## Deployment

[cis3260.socs.uoguelph.ca:36120](http://cis3260.socs.uoguelph.ca:36120)

## M3 Design

- [x] Our group's final M3 design (Group 12, Omweso)
- [ ] The other group's final M3 design that we implemented

## Application Model

- Game logic: `lib/omweso`
- Rails loader: `config/initializers/omweso.rb`
- Original terminal interface: `ruby omweso.rb`

## Code Source

- [ ] Our code
- [x] Our implementation team's code (Group 7)
- [ ] AI-generated code
