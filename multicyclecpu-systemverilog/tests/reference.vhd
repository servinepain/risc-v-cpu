library ieee;
use ieee.std_logic_1164.all;
use std.textio.all;

entity reference is end entity;
architecture test of reference is
    subtype word is std_logic_vector(31 downto 0);
    signal a, b, y : word;
    signal s : std_logic;
begin
    dut : entity work.mux_2to1 port map (a, b, y, s);
    process
        file vectors : text open write_mode is "vectors.txt";
        variable row : line;
        variable bit_mask : word;
        constant selectors : std_logic_vector(0 to 3) := "01XZ";
        procedure check(left, right : word) is
        begin
            a <= left;
            b <= right;
            for i in selectors'range loop
                s <= selectors(i);
                wait for 1 ns;
                if s = '0' then
                    assert y = left severity failure;
                else
                    assert y = right severity failure;
                end if;
                write(row, to_string(a) & " " & to_string(b) & " " &
                           to_string(s) & " " & to_string(y));
                writeline(vectors, row);
            end loop;
        end procedure;
    begin
        check(x"00000000", x"FFFFFFFF");
        check(x"FFFFFFFF", x"00000000");
        check(x"AAAAAAAA", x"55555555");
        check(x"80000000", x"7FFFFFFF");
        check(x"12345678", x"12345678");
        check(x"XZ012345", x"6789ZXAB");
        for i in 0 to 31 loop
            bit_mask := (others => '0');
            bit_mask(i) := '1';
            check(bit_mask, not bit_mask);
        end loop;
        wait;
    end process;
end architecture;
