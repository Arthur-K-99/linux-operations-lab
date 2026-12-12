.PHONY: test-lab0 test-lab1 test-lab2 test-lab4 test-all

test-lab0:
	./tests/test-lab0.sh

test-lab1:
	./tests/test-lab1.sh

test-lab2:
	./tests/test-lab2.sh

test-lab4:
	./tests/test-lab4.sh

test-all: test-lab0 test-lab1 test-lab2 test-lab4
