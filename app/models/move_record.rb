# Stores a move's starting pit and its ordered Normal/Reverse choices.
class MoveRecord < ApplicationRecord
  belongs_to :game_record
end
