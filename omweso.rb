# Entry script: creates a MatchController, a Presentation(controller, $stdout) and a
# PlayerInteraction(controller, presentation, $stdin, $stdout), then calls run().
require_relative "lib/omweso/match_controller"
require_relative "lib/omweso/presentation"
require_relative "lib/omweso/player_interaction"

controller = MatchController.new
presentation = Presentation.new(controller, $stdout)
PlayerInteraction.new(controller, presentation, $stdin, $stdout).run
