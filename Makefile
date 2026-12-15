# Programme principal
PROGRAMME := MatrixMultiplier

# Compilateur C++
CXX := g++
CXXFLAGS := -std=c++17 -Wall -Wextra

# Sources du module CPP input
CPP_DIR := CPP\ input
SOURCES := $(CPP_DIR)/input.cpp $(CPP_DIR)/design.cpp
HEADERS := $(CPP_DIR)/design.h

.PHONY: all clean rebuild

all: $(PROGRAMME)

$(PROGRAMME): $(SOURCES) $(HEADERS)
	$(CXX) $(CXXFLAGS) -I"CPP input" $(SOURCES) -o $(PROGRAMME)

clean:
	rm -f $(PROGRAMME)

rebuild: clean all
