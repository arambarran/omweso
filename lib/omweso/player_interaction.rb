# PlayerInteraction — Player View
# Responsibility: Handles the player's commands, setup entries and direction choices.
# Writes prompts and input feedback, sends commands to MatchController, and asks
# Presentation to display the board and results.
# Exact text: see the design's Preliminary UI Design section.
class PlayerInteraction
  # controller: MatchController
  # presentation: Presentation
  # input: IO   — normally $stdin
  # output: IO  — normally $stdout

  # Stores the controller, the presentation and the two streams.
  # Called by: the entry script.
  def initialize(controller, presentation, input, output)
    @controller = controller
    @presentation = presentation
    @input = input
    @output = output
  end

  # Writes the welcome message and calls start_new_game(). If that returns false (end of
  # input), returns. Otherwise calls submit_move() repeatedly until it returns false or
  # controller.game_result() is not nil.
  # Called by: the entry script.
  def run
    @output.puts "Welcome to Omweso! North plays rows a-b, South plays rows c-d."
    if start_new_game
      while @controller.game_result.nil?
        break unless submit_move
      end
    end
  end

  # Writes the start prompt and reads commands with read_command() until the Player types
  # start (invalid-command message otherwise). Then controller.start_game(),
  # presentation.present_board_state(), announces the starting side. While
  # controller.next_arranger() returns a side, arrange_seeds(side). Returns false if input
  # ends, true when both arrangements are approved.
  # Called by: PlayerInteraction itself, from run (UC-V1).
  def start_new_game
    loop do
      @output.puts "Type start to begin."
      command = read_command
      return false if command.nil?

      until command == "start"
        @output.puts "Invalid command. Type start to begin."
        command = read_command
        return false if command.nil?
      end

      response = @controller.start_game
      if response[:kind] == :rejected
        @output.puts "Start rejected: #{response[:reason]}."
      elsif response[:kind] == :approved
        @presentation.present_board_state
        @output.puts "#{response[:starter].to_s.capitalize} was chosen to start and will arrange first."
        break
      end
    end

    while (side = @controller.next_arranger)
      return false unless arrange_seeds(side)
    end
    true
  end

  # Announces the arranging side, reads its two rows with read_row() (a and b for North,
  # c and d for South), sends the 16 counts in the order typed to
  # controller.submit_arrangement(side, counts). Rejected: show reason, re-enter both rows.
  # Approved: confirmation (+ "The game is ready." if next_arranger() is now nil),
  # presentation.present_board_state(), return true. Returns false if input ends.
  # Called by: PlayerInteraction itself (UC-V1, UC-V2).
  def arrange_seeds(side)
    @output.puts "#{side.to_s.capitalize}, arrange your 32 Seeds."

    if side == :north
      side_rows = ["a", "b"]
    elsif side == :south
      side_rows = ["c", "d"]
    end

    loop do
      row = read_row(side_rows[0])
      return false if row.nil?
      counts = row

      row = read_row(side_rows[1])
      return false if row.nil?
      counts = counts + row

      response = @controller.submit_arrangement(side, counts)
      if response[:kind] == :rejected
        @output.puts "Arrangement rejected: #{response[:reason]}. Try again." 
      elsif response[:kind] == :approved
        @output.print "#{side.to_s.capitalize}'s Arrangement approved."
        @output.print " The game is ready." if @controller.next_arranger.nil?
        @output.puts ""
        @presentation.present_board_state
        return true
      end
    end
  end

  # Reads a pit with read_command(); invalid-pit message if not a coordinate, otherwise
  # controller.make_move(pit). Rejection -> show and retry. While the response asks for a
  # direction: direction prompt, read n or r (invalid-choice message otherwise),
  # controller.submit_direction(direction). When completed: presentation.present_move_result(),
  # return true. Returns false if input ends.
  # Called by: PlayerInteraction itself, from run (UC-V3).
  def submit_move
    loop do
      pit = read_command
      return false if pit.nil?

      if pit.length == 2 && ["a", "b", "c", "d"].include?(pit[0]) && ["1", "2", "3", "4", "5", "6", "7", "8"].include?(pit[1])
        pit_response = @controller.make_move(pit)

        if pit_response[:kind] == :rejected
          @output.puts "Move rejected: #{pit_response[:reason]}."
        elsif pit_response[:kind] == :direction_choice_required
          saved_response = pit_response
          loop do
            @output.puts "Both directions are legal from #{saved_response[:origin]}."
            @output.puts "Sow (n)ormal or (r)everse?"
            direction = read_command
            return false if direction.nil?

            while direction != "n" && direction != "r"
              @output.puts "Invalid choice. Enter n or r:"
              direction = read_command
              return false if direction.nil?
            end

            dir_response = @controller.submit_direction(direction == "n" ? :normal : :reverse)
            if dir_response[:kind] == :rejected
              @output.puts "Direction rejected: #{dir_response[:reason]}. Try again."
            elsif dir_response[:kind] == :direction_choice_required
              saved_response = dir_response
            elsif dir_response[:kind] == :completed
              break
            end
          end
          break
        elsif pit_response[:kind] == :completed
          break
        end
      else
        @output.puts "Invalid pit. Enter a row a-d and a column 1-8, e.g. a2." 
      end
    end
    @presentation.present_move_result()
    true
  end

  private

  # Writes the input marker "> ", reads a line, returns it trimmed and lower-cased, or nil
  # at end of input.
  # Called by: PlayerInteraction itself (UC-V1, UC-V3).
  def read_command
    @output.print "> "
    line = @input.gets
    line.nil? ? nil : line.strip.downcase
  end

  # Writes the prompt for the row and reads a line with read_command(). If not eight whole
  # numbers, writes the invalid-row message and asks again. Returns the eight numbers, or
  # nil at end of input.
  # Called by: PlayerInteraction itself (UC-V2).
  def read_row(row)
    loop do
      @output.puts "Row #{row} (pits 1-8):"
      line = read_command
      return nil if line.nil?
      
      numbers = line.split
      return numbers.map(&:to_i) if numbers.length == 8 && numbers.all? { |n| n.match?(/\A\d+\z/) }
      @output.puts "Invalid row. Enter 8 whole numbers separated by spaces."
    end
  end
end
