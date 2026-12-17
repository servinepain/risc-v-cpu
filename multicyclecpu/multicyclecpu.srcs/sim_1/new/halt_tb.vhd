
LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;

ENTITY halt_tb IS
END ENTITY;

ARCHITECTURE tb OF halt_tb IS

    SIGNAL clock  : STD_LOGIC := '0';
    SIGNAL reset  : STD_LOGIC := '0';
    SIGNAL result : STD_LOGIC_VECTOR(31 DOWNTO 0)
                   := (OTHERS => '0');

BEGIN

    DUT : ENTITY work.multi_cycle_riscv(structural)
        PORT MAP(
            clock  => clock,
            reset  => reset,
            result => result
        );

    -- Clock generation
    PROCESS
    BEGIN
        WAIT FOR 2 ns;
        clock <= NOT clock;
    END PROCESS;

    PROCESS
    BEGIN
        -- Reset

        reset <= '1';
        WAIT FOR 1 ns;
        reset <= '0';
    
    WAIT FOR 30 ns;
    
        -- Reset again to leave HALT
        reset <= '1';
        WAIT FOR 2 ns;
        reset <= '0';
        WAIT;
    END PROCESS;

END ARCHITECTURE;



