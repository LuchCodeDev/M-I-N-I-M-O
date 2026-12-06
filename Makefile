all: build lint test

build:
	./build.sh

lint: build
	shellcheck minimo.sh build.sh tests/run.sh dist/minimo.sh \
	  assets/scripts/fondo-vigia.sh assets/plasma-wallpaper/contents/code/stats.sh
	python3 -I -c "import ast, sys; ast.parse(open(sys.argv[1]).read())" assets/scripts/sounds.py

test: build
	tests/run.sh

clean:
	rm -rf dist

.PHONY: all build lint test clean
