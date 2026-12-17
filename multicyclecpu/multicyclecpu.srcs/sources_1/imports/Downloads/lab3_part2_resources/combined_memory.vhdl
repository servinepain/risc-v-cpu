------------------------------------------------------------------------
-- University  : University of Alberta
-- Course      : ECE 410
-- Project     : Lab 3
-- File        : data_memory.vhdl
-- Authors     : Antonio Alejandro Andara Lara, Andrew Letts, Zach Ren
-- Date        : 02-Dec-2025
------------------------------------------------------------------------
-- Description  : 1 KB data memory with 32-bit read/write interface.
--                Supports synchronous writes and asynchronous reads.
--Current implementation:  Positive, 2x2 matrix multiplication.
------------------------------------------------------------------------

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;

ENTITY combined_mem IS
    --Adding modular testbench program selection for quickswap testing.
    generic (program_select : integer := 0);
    
    PORT (
        clock      : IN STD_LOGIC;
        write_en   : IN STD_LOGIC;
        address    : IN STD_LOGIC_VECTOR(31 DOWNTO 0);
        write_data : IN STD_LOGIC_VECTOR(31 DOWNTO 0);
        data       : OUT STD_LOGIC_VECTOR(31 DOWNTO 0)
    );
END ENTITY;

ARCHITECTURE rtl OF combined_mem IS

    TYPE memory_data is array (0 to 1023) of std_logic_vector(7 downto 0);
    
    CONSTANT PROGRAM_0 : memory_data := (
    
        -- Initialize registers
        0 => x"93", 1 => x"02",  2 => x"70",  3 => x"00", -- ADDI x5, x0, 7
        4 => x"13",  5 => x"03",  6 => x"30", 7 => x"00", -- ADDI x6, x0, 3
        -- SUB tests
        8 => x"DB",  9 => x"83", 10 => x"62", 11 => x"40", -- SUB x7, x5, x6 = 4
        12 => x"5B", 13 => x"04", 14 => x"53", 15 => x"40", -- SUB x8, x6, x5 = -4
        16 => x"DB", 17 => x"84", 18 => x"52", 19 => x"40", -- SUB x9, x5, x5 = 0
        20 => x"5B", 21 => x"05", 22 => x"50", 23 => x"40", -- SUB x10, x0, x5 = -7
        -- HALT
        24 => x"0B", 25 => x"00", 26 => x"00", 27 => x"00",
    
        OTHERS => (OTHERS => '0')
    );

    
    CONSTANT PROGRAM_1 : memory_data := (
        -- ADDI TEST
        -- Test 1: 0 + 7 = 7
        0 => x"93",  1 => x"02", 2 => x"70", 3  => x"00", -- ADDI x5, x0, 7
        -- Test 2: 0 + 3 = 3
        4 => x"13",  5 => x"03",  6 => x"30",  7 => x"00", -- ADDI x6, x0, 3
        -- Test 3: 7 + 5 = 12
        8  => x"93",  9  => x"83", 10 => x"52", 11 => x"00", -- ADDI x7, x5, 5
        -- Initialize x8 to 10
        12 => x"13", 13 => x"04", 14 => x"A0", 15 => x"00", -- ADDI x8, x0, 10
        -- Test 4: 10 + (-3) = 7
        16 => x"93", 17 => x"04", 18 => x"D4", 19 => x"FF", -- ADDI x9, x8, -3
        -- HALT
        20 => x"0B", 21 => x"00", 22 => x"00", 23 => x"00",
    OTHERS => (OTHERS => '0')
);

    
    CONSTANT PROGRAM_2 : memory_data := (
        -- BNE TEST
        --Initialize registers
        0  => x"93",  1  => x"02",  2  => x"70",  3  => x"00", -- ADDI x5, x0, 7
        4  => x"13",  5  => x"03",  6  => x"30",  7  => x"00", -- ADDI x6, x0, 3
        -- BNE taken: skip x7 = 99
        8  => x"2B",  9  => x"94", 10 => x"62", 11 => x"00", -- BNE x5, x6, +8
        12 => x"93", 13 => x"03", 14 => x"30", 15 => x"06", -- ADDI x7, x0, 99 (skipped)
        16 => x"93", 17 => x"03", 18 => x"A0", 19 => x"02", -- ADDI x7, x0, 42
        -- BNE not taken: equal operands
        20 => x"2B", 21 => x"94", 22 => x"52", 23 => x"00", -- BNE x5, x5, +8
        24 => x"13", 25 => x"04", 26 => x"B0", 27 => x"00", -- ADDI x8, x0, 11
        -- BNE taken: skip x9 = 99
        28 => x"2B", 29 => x"04", 30 => x"53", 31 => x"00", -- BNE x6, x5, +8
        32 => x"93", 33 => x"04", 34 => x"30", 35 => x"06", -- ADDI x9, x0, 99 (skipped)
        36 => x"93", 37 => x"04", 38 => x"90", 39 => x"00", -- ADDI x9, x0, 9
        -- BNE not taken: equal operands
        40 => x"2B", 41 => x"04", 42 => x"63", 43 => x"00", -- BNE x6, x6, +8
        44 => x"13", 45 => x"05", 46 => x"A0", 47 => x"00", -- ADDI x10, x0, 10
        -- HALT
        48 => x"0B", 49 => x"00", 50 => x"00", 51 => x"00",
        OTHERS => (OTHERS => '0')
    );

    
    CONSTANT PROGRAM_3 : memory_data := (

    -- Initialize registers
    0  => x"93",  1  => x"02",  2  => x"70",  3  => x"00", -- ADDI x5, x0, 7
    4  => x"13",  5  => x"03",  6  => x"30",  7  => x"00", -- ADDI x6, x0, 3

    -- ADD and custom SUB
    8  => x"B3",  9  => x"83", 10 => x"62", 11 => x"00", -- ADD x7, x5, x6 = 10
    12 => x"5B", 13 => x"84", 14 => x"62", 15 => x"40", -- SUB x8, x5, x6 = 4

    -- Store and load
    16 => x"23", 17 => x"20", 18 => x"70", 19 => x"10", -- SW x7, 256(x0)
    20 => x"83", 21 => x"24", 22 => x"00", 23 => x"10", -- LW x9, 256(x0)

    -- BNE taken: skip the next instruction
    24 => x"2B", 25 => x"94", 26 => x"62", 27 => x"00", -- BNE x5, x6, +8
    28 => x"13", 29 => x"05", 30 => x"30", 31 => x"06", -- ADDI x10, x0, 99 (skipped)
    32 => x"13", 33 => x"05", 34 => x"A0", 35 => x"02", -- ADDI x10, x0, 42

    -- BNE not taken: registers are equal
    36 => x"2B", 37 => x"94", 38 => x"52", 39 => x"00", -- BNE x5, x5, +8
    40 => x"93", 41 => x"05", 42 => x"B0", 43 => x"00", -- ADDI x11, x0, 11

    -- BEQ not taken
    44 => x"63", 45 => x"84", 46 => x"62", 47 => x"00", -- BEQ x5, x6, +8
    48 => x"93", 49 => x"06", 50 => x"D0", 51 => x"00", -- ADDI x13, x0, 13

    -- BEQ taken: skip the next instruction
    52 => x"63", 53 => x"84", 54 => x"52", 55 => x"00", -- BEQ x5, x5, +8
    56 => x"13", 57 => x"06", 58 => x"30", 59 => x"06", -- ADDI x12, x0, 99 (skipped)
    60 => x"13", 61 => x"06", 62 => x"C0", 63 => x"00", -- ADDI x12, x0, 12

    -- Stop execution
    64 => x"0B", 65 => x"00", 66 => x"00", 67 => x"00", -- HALT

    OTHERS => (OTHERS => '0')
);

            
    CONSTANT PROGRAM_4 : memory_data := (
        --================================================--
        -- MATRIX MULTIPLY, INVERTIBIBILITY test program
        ----------------------------------------------------
        -- Positive 2x2 Matrix Determinant
        -- Matrix:
        -- [ 2  3 ]
        -- [ 1  4 ]
        --
        -- Calculate a * d = 2 * 4 = 8 using repeated addition.
        -- Calculate b * c = 3 * 1 = 3 using repeated addition.
        -- Determinant = (a * d) - (b * c) = 8 - 3 = 5.
        -- Since the determinant is nonzero, the matrix is invertible (FLAG SET TO 1).
        --================================================--
        
        --REGISTER/RESULT INITIALIZATION
        0 => x"93", 1 => x"02", 2 => x"20", 3 => x"00", -- ADDI x5, x0, 2 -> store element a=2 in reg5
        4 => x"13", 5 => x"03", 6 => x"40", 7 => x"00", -- ADDI x6, x0, 4 -> store element d=4 in reg6
        8 => x"93", 9 => x"03", 10 => x"30", 11 => x"00", -- ADDI x7, x0, 3 -> b=3 in x7
        12 => x"13", 13 => x"04", 14 => x"10", 15 => x"00", -- ADDI x8, x0, 1 -> c=1 in x8
        16 => x"13", 17 => x"05", 18 => x"00", 19 => x"00", -- ADDI x10, x0, 0 -> a*d=0 in reg10
        
        --FIRST MULTIPLICATION STAGE
        20 => x"93", 21 => x"85", 22 => x"02", 23 => x"00", -- ADDI x11, x5, 0 -> use a=2 (reg5) as the counter
        24 => x"33", 25 => x"05", 26 => x"65", 27 => x"00", -- ADD x10, x10, x6 -> add d=4 to the first multiplication result (this is what repeats for multiplication)
        28 => x"93", 29 => x"85", 30 => x"F5", 31 => x"FF", -- ADDI x11, x11, -1 -> decrement counter by 1
        32 => x"AB", 33 => x"9C", 34 => x"05", 35 => x"FE", -- BNE x11, x0, -8 -> check if counter = 0: repeat the first addition loop until counter reaches 0 for multiplication.

        --SECOND MULTIPLICATION STAGE
        36 => x"93", 37 => x"06", 38 => x"00", 39 => x"00", -- ADDI x13, x0, 0 -> initialize (b*c)=0
        40 => x"13", 41 => x"07", 42 => x"04", 43 => x"00", -- ADDI x14, x8, 0 -> use c=1 as the counter
        44 => x"B3", 45 => x"86", 46 => x"76", 47 => x"00", -- ADD x13, x13, x7 -> add b to the second product.
        48 => x"13", 49 => x"07", 50 => x"F7", 51 => x"FF", -- ADDI x14, x14, -1 -> decrease counter by 1
        52 => x"AB", 53 => x"1C", 54 => x"07", 55 => x"FE", -- BNE x14, x0, -8 -> go back 2 instructions if counter not 0
        
        -- DETERMINANT CALCULATION AND INVERTIBILITY CHECK
        56 => x"DB", 57 => x"07", 58 => x"D5", 59 => x"40", -- SUB x15, x10, x13 -> (a*d)-(b*c) into x15
        60 => x"13", 61 => x"08", 62 => x"10", 63 => x"00", -- ADDI x16, x0, 1 -> assume invertible, set invertible flag to 1
        64 => x"2B", 65 => x"94", 66 => x"07", 67 => x"00", -- BNE x15, x0, +8 -> skip next instruction if determinant is actually 0 (skip if invertible)
        68 => x"13", 69 => x"08", 70 => x"00", 71 => x"00", -- ADDI x16, x0, 0 -> if non-invertible, set flag to 0
        72 => x"0B", 73 => x"00", 74 => x"00", 75 => x"00", -- HALT- 
        OTHERS => (OTHERS => '0')
    );
    
    FUNCTION initialize_memory(selection : INTEGER) RETURN memory_data IS
    BEGIN
        CASE selection IS
            WHEN 0 => RETURN PROGRAM_0;
            WHEN 1 => RETURN PROGRAM_1;
            WHEN 2 => RETURN PROGRAM_2;
            WHEN 3 => RETURN PROGRAM_3;
            WHEN 4 => RETURN PROGRAM_4;
            WHEN OTHERS => RETURN PROGRAM_0;
        END CASE;
    END FUNCTION;
    
    --initialize memory to correct program test selection
    SIGNAL RAM : memory_data := initialize_memory(program_select);
    SIGNAL addr_int : INTEGER := 0;

BEGIN
    addr_int <= to_integer(unsigned(address(9 DOWNTO 0))); -- Address conversion fits 1 KB

    PROCESS (clock)
    BEGIN
        IF rising_edge(clock) AND write_en = '1' THEN
            RAM(addr_int)     <= write_data(7 DOWNTO 0);
            RAM(addr_int + 1) <= write_data(15 DOWNTO 8);
            RAM(addr_int + 2) <= write_data(23 DOWNTO 16);
            RAM(addr_int + 3) <= write_data(31 DOWNTO 24);
        END IF;
    END PROCESS;

    -- read 4 consecutive bytes form one 32-bit word
    data <= RAM(addr_int + 3) &
            RAM(addr_int + 2) &
            RAM(addr_int + 1) &
            RAM(addr_int);

END ARCHITECTURE rtl;
