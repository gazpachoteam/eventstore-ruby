require_relative 'lib/eventstore_ruby/version'

Gem::Specification.new do |spec|
  spec.name          = 'eventstore_ruby'
  spec.version       = EventStoreRuby::VERSION
  spec.authors       = ['Manuel Ortega']
  spec.email         = ['maoc84@gmail.com']

  spec.summary       = 'Ruby port of the @eventstore-typescript library.'
  spec.description   = 'A Ruby gem providing the same event-sourcing primitives and in-memory/Postgres stores as the @eventstore-typescript package.'
  spec.license       = 'MIT'

  spec.files         = Dir['lib/**/*.rb'] + %w[CHANGELOG.md README.md LICENSE]
  spec.require_paths = ['lib']

  spec.add_dependency 'concurrent-ruby', '~> 1.2'
  spec.add_dependency 'pg', '>= 1.4'
  spec.add_development_dependency 'minitest', '~> 5.18'

  spec.metadata['rubygems_mfa_required'] = 'true'
end 