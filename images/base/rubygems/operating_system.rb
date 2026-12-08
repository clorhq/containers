# Use RubyGems' per-user install directory while keeping the bundled gems on
# the default search path. Respect an explicit GEM_HOME.
ENV["GEM_HOME"] = Gem.user_dir if !Process.euid.zero? && ENV["GEM_HOME"].to_s.empty?
