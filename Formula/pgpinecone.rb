class Pgpinecone < Formula
  desc "Pinecone for Postgres: pgvector SQL backed by Pinecone's vector engine"
  homepage "https://github.com/pinecone-io/pg_pinecone"
  url "https://github.com/pinecone-io/pg_pinecone/archive/refs/tags/v0.14.0.tar.gz"
  sha256 "1d2ad5e77c638f8a3bc0d10590022f080b4d3be09971f1c457c27baa5e5686a8"
  license "Apache-2.0"

  depends_on "postgresql@18" => [:build, :test]
  depends_on "rust" => :build
  depends_on "pgvector"

  on_linux do
    depends_on "llvm" => :build
    depends_on "openssl@4" => :build
    depends_on "pkgconf" => :build
  end

  # cargo-pgrx must match the pgrx crate version exactly.
  resource "cargo-pgrx" do
    url "https://github.com/pgcentralfoundation/pgrx/archive/refs/tags/v0.19.2.tar.gz"
    sha256 "5d36b7d92f334550ff35a732493889fa746456467187246fff266319b2c55c6d"
  end

  deny_network_access! :build

  def fetch
    # All targets: `cargo pgrx package` runs `cargo metadata`, which resolves every platform.
    system "cargo", "fetch", "--locked"
    resource("cargo-pgrx").stage(buildpath/"pgrx")
    cd(buildpath/"pgrx") { system "cargo", "fetch", *std_cargo_fetch_args }
  end

  def install
    postgresql = Formula["postgresql@18"]
    pg_config = postgresql.opt_bin/"pg_config"
    ENV["CARGO_NET_OFFLINE"] = "true"
    system "cargo", "install", *std_cargo_args(root: buildpath/"tools", path: "pgrx/cargo-pgrx")
    ENV.prepend_path "PATH", buildpath/"tools/bin"
    ENV["PGRX_HOME"] = buildpath/".pgrx"
    ENV["PGRX_PG_CONFIG_PATH"] = pg_config
    cd "pg_pinecone" do
      system "cargo", "--locked", "pgrx", "package", "--pg-config", pg_config, "--out-dir", buildpath/"stage"
    end
    (lib/postgresql.name).install Dir[buildpath/"stage/**/pg_pinecone.{so,dylib}"]
    (share/postgresql.name/"extension").install Dir[buildpath/"stage/**/extension/pg_pinecone*"]
  end

  def caveats
    <<~EOS
      The remote engine needs pg_pinecone preloaded. Add to postgresql.conf and restart:
        shared_preload_libraries = 'pg_pinecone'
      After upgrading this formula, run in each database:
        ALTER EXTENSION pg_pinecone UPDATE;
    EOS
  end

  test do
    ENV["LC_ALL"] = "C"
    postgresql = Formula["postgresql@18"]
    pg_ctl = postgresql.opt_bin/"pg_ctl"
    psql = postgresql.opt_bin/"psql"
    port = free_port

    datadir = testpath/postgresql.name
    system pg_ctl, "initdb", "-D", datadir
    (datadir/"postgresql.conf").write <<~EOS, mode: "a+"
      port = #{port}
      unix_socket_directories = '#{testpath}'
    EOS
    system pg_ctl, "start", "-D", datadir, "-l", testpath/"log-#{postgresql.name}"
    begin
      sql = <<~SQL
        CREATE EXTENSION vector;
        CREATE EXTENSION pg_pinecone;
        CREATE TABLE items (id bigint PRIMARY KEY, embedding vector(3));
        INSERT INTO items VALUES (1, '[1,2,3]'), (2, '[4,5,6]'), (3, '[7,8,9]');
        \\o /dev/null
        SELECT pinecone.create_index('items', 'embedding');
        \\o
        SELECT id FROM items ORDER BY embedding <=> '[1,2,4]' LIMIT 2;
      SQL
      output = pipe_output("#{psql} -h #{testpath} -p #{port} -tAq -v ON_ERROR_STOP=1 postgres", sql, 0)
      assert_equal "1\n2\n", output
    ensure
      system pg_ctl, "stop", "-D", datadir
    end
  end
end
