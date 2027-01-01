namespace :mail do
  desc 'Send one test email and say what happened: bin/rails mail:test TO=you@example.com'
  task test: :environment do
    puts MailCheck.new(ENV.fetch('TO', nil)).call
  rescue MailCheck::Failed => e
    abort e.message
  end
end
