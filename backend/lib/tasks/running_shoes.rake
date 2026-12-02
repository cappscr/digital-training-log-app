namespace :running_shoes do
  desc "Destroy all running shoes and re-seed (development only)"
  task reseed: :environment do
    abort "Refusing to run outside development" unless Rails.env.development?

    count = RunningShoe.count
    RunningShoe.destroy_all
    puts "Destroyed #{count} running shoes"

    Rake::Task["db:seed"].invoke
  end
end
