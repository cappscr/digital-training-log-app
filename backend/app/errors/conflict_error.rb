class ConflictError < ApplicationError
  problem_type "conflict"
  problem_title "Conflict"
  problem_status 409
end
