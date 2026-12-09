# Homebrew Tap for Pinecone

Pinecone employees should see development information in [CONTRIBUTING](./CONTRIBUTING.md)

### What is Homebrew?

Homebrew is a package manager primarily used by Mac OS and some Linux users. See  [https://brew.sh](https://brew.sh/) for details. 

Before you can install software from our tap, you must [Install Homebrew](https://brew.sh/).

### What is a Tap?

This is Pinecone's official [Homebrew tap](https://docs.brew.sh/Taps). Homebrew taps are third-party repositories containing formulae and casks for software not included in [homebrew-core](https://github.com/Homebrew/homebrew-core) or [homebrew-cask](https://github.com/Homebrew/homebrew-cask).

## Install

If you are a pinecone employee working on this prior to public release, please see these [allternate instructions](./CONTRIBUTING.md).

### Install the tap

```sh
brew tap pinecone-io/tap
```

### Install the Pinecone CLI

```sh
brew install --cask pinecone-io/tap/pinecone
```

### Install pg_pinecone (Pinecone for Postgres)

```sh
brew install pinecone-io/tap/pgpinecone
```

Builds from source for Homebrew's `postgresql@18` and installs `pgvector` alongside it.
