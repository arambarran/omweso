# Presentation — Player View
# Responsibility: Displays the board, completed moves and final result. Reads copies from
# MatchController and writes the text-based displays. Does not read input or submit moves.
# Exact text: see the design's Preliminary UI Design section (copy spacing exactly).
class Presentation
    # initializes the presentation
    def initialize(controller, output)
      @controller = controller
      @output = output
    end
  
    # shows the board
    def present_board_state
      state = @controller.board_state
  
      # stops if there is no board state
      return if state.nil?
      @output.puts
  
      # gets the number of seeds in each row
      counts = state[:counts]
  
      @output.puts "       1     2     3     4     5     6     7     8"
      @output.puts "  |==================================================|"
  
      @output.puts format_row("a", counts[0])
      @output.puts format_row("b", counts[1])
  
      @output.puts "  |==================================================|"
  
      @output.puts format_row("c", counts[2])
      @output.puts format_row("d", counts[3])
  
      @output.puts "  |==================================================|"
      @output.puts
  
      # checks if the game is active
      if state[:phase] == :active
        # gets the current player's side
        side = state[:current_side].to_s.capitalize
        @output.puts "#{side}'s turn. Choose a pit:"
      end
    end
  
    # shows the completed move
    def present_move_result
      move = @controller.last_completed_move_info
  
      # stops if there is no completed move
      return if move.nil?
  
      side = move[:side].to_s.capitalize
      laps = move[:laps]
  
      # checks whether any lap resulted in a capture
      no_capture = laps.none? do |lap|
        !lap[:capture].nil?
      end
  
      # displays each lap of the completed move
      laps.each_with_index do |lap, index|
        direction_text = ""
  
        # checks which sowing direction was used
        if lap[:direction] == :reverse
          direction_text = " in reverse"
        elsif lap[:explicit_choice] && lap[:direction] == :normal
          direction_text = " in the normal direction"
        end
  
        # creates the message for the type of lap
        lap_line = case lap[:kind]
                   when :starting
                     "#{side} sowed #{lap[:held]} Seeds#{direction_text} " \
                     "from #{lap[:origin]}, ending in #{lap[:landing]}."
  
                   when :relay
                     "#{side} relayed #{lap[:held]} Seeds#{direction_text} " \
                     "from #{lap[:origin]}, ending in #{lap[:landing]}."
  
                   when :resow
                     "#{side} re-sowed #{lap[:held]} captured Seeds#{direction_text} " \
                     "from #{lap[:origin]}, ending in #{lap[:landing]}."
                   end
  
        # shows no capture if there was none
        if no_capture && index == laps.length - 1
          lap_line += " No Capture."
        end
  
        @output.puts lap_line
  
        # shows the capture
        capture = lap[:capture]
  
        if capture
          @output.puts "#{side} captured #{capture[:held]} Seeds " \
                       "from column #{capture[:column]} and re-sows them " \
                       "from #{capture[:origin]}."
        end
      end
  
      # shows the updated board
      present_board_state
  
      # checks if the game is over
      result = @controller.game_result
  
      present_game_result(result) unless result.nil?
    end
  
    # shows the game result
    def present_game_result(result)
      if result[:outcome] == :won
        winner = result[:winner].to_s.capitalize
  
        @output.puts "Game over. #{winner} wins!"
        @output.puts "#{result[:reason]}."
  
      elsif result[:outcome] == :annulled
        @output.puts "Game over. The game is annulled because the Move could not be completed."
        @output.puts "There is no winner."
      end
    end
  
    private
  
    # formats a row of the board
    def format_row(label, counts)
      cells = counts.map do |count|
        format("[%2d]", count)
      end
  
      "#{label} |  #{cells.join('  ')}  |"
    end
  end
