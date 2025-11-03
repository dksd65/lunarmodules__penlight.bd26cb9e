FROM alpine:3.19

ARG LUA_VERSION=5.4

RUN apk add --no-cache \
    bash \
    build-base \
    ca-certificates \
    curl \
    git \
    openssl \
    readline-dev \
    unzip \
    wget \
    && rm -rf /var/cache/apk/*

ENV SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt

RUN if [ "$LUA_VERSION" = "5.1" ]; then \
        apk add --no-cache lua5.1 lua5.1-dev && \
        ln -sf /usr/bin/lua5.1 /usr/bin/lua; \
    elif [ "$LUA_VERSION" = "5.2" ]; then \
        apk add --no-cache lua5.2 lua5.2-dev && \
        ln -sf /usr/bin/lua5.2 /usr/bin/lua; \
    elif [ "$LUA_VERSION" = "5.3" ]; then \
        apk add --no-cache lua5.3 lua5.3-dev && \
        ln -sf /usr/bin/lua5.3 /usr/bin/lua; \
    elif [ "$LUA_VERSION" = "5.4" ]; then \
        apk add --no-cache lua5.4 lua5.4-dev && \
        ln -sf /usr/bin/lua5.4 /usr/bin/lua; \
    elif [ "$LUA_VERSION" = "luajit" ]; then \
        apk add --no-cache luajit luajit-dev && \
        ln -sf /usr/bin/luajit /usr/bin/lua; \
    fi

RUN curl -L https://luarocks.org/releases/luarocks-3.9.2.tar.gz | tar xz && \
    cd luarocks-3.9.2 && \
    if [ "$LUA_VERSION" = "luajit" ]; then \
        ./configure --with-lua-include=/usr/include/luajit-2.1 --lua-suffix=jit; \
    else \
        ./configure --with-lua=/usr --lua-version=$LUA_VERSION; \
    fi && \
    make && make install && \
    cd .. && rm -rf luarocks-3.9.2

RUN luarocks install luafilesystem && \
    luarocks install busted && \
    luarocks install luacov && \
    luarocks install luacov-coveralls

WORKDIR /penlight

COPY lua/ ./lua/
COPY tests/ ./tests/
COPY spec/ ./spec/
COPY examples/ ./examples/
COPY docs/ ./docs/
COPY run.lua ./
COPY test-runner.lua ./
COPY show-coverage.lua ./

RUN chmod +x show-coverage.lua

ENV LUA_PATH="/penlight/lua/?.lua;/penlight/lua/?/init.lua;;"

CMD ["sh"]
