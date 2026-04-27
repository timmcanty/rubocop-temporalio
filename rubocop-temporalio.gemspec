# frozen_string_literal: true

require_relative "lib/rubocop/temporalio/version"

Gem::Specification.new do |spec|
  spec.name = "rubocop-temporalio"
  spec.version = RuboCop::Temporalio::VERSION
  spec.authors = ["Tim Canty"]
  spec.email = ["timmcanty@gmail.com"]

  spec.summary = "RuboCop cops for Temporal.io Ruby SDK"
  spec.description = "RuboCop cops for Temporal.io Ruby SDK"
  spec.homepage = "https://github.com/timmcanty/rubocop-temporalio"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.3.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"
  spec.metadata["default_lint_roller_plugin"] = "RuboCop::Temporalio::Plugin"

  # Specify which files should be added to the gem when it is released.
  # The `git ls-files -z` loads the files in the RubyGem that have been added into git.
  gemspec = File.basename(__FILE__)
  spec.files = IO.popen(%w[git ls-files -z], chdir: __dir__, err: IO::NULL) do |ls|
    ls.readlines("\x0", chomp: true).reject do |f|
      (f == gemspec) ||
        f.start_with?(*%w[bin/ test/ spec/ features/ .git appveyor Gemfile])
    end
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  spec.add_dependency "lint_roller", "~> 1.1"
  spec.add_dependency "rubocop", ">= 1.72.0", "< 2.0"

  # For more information and examples about making a new gem, check out our
  # guide at: https://bundler.io/guides/creating_gem.html
end
