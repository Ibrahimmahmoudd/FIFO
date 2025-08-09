library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity async_fifo_tb is
end entity async_fifo_tb;

architecture tb of async_fifo_tb is
    constant DATA_WIDTH  : integer := 8;
    constant FIFO_DEPTH  : integer := 16;
    constant WR_CLK_PERIOD : time := 10 ns; 
    constant RD_CLK_PERIOD : time := 15 ns; 
    signal wr_clk, rd_clk, rst, wr_en, rd_en, full, empty : std_logic;
    signal wr_data, rd_data : std_logic_vector(DATA_WIDTH-1 downto 0); 

begin
    uut: entity work.async_fifo
        generic map (
            DATA_WIDTH => DATA_WIDTH,
            FIFO_DEPTH => FIFO_DEPTH
        )
        port map (
            wr_clk  => wr_clk,
            rd_clk  => rd_clk,
            rst     => rst,
            wr_en   => wr_en,
            wr_data => wr_data,
            rd_en   => rd_en,
            rd_data => rd_data,
            full    => full,
            empty   => empty
        );

    process
    begin
        while true loop
            wr_clk <= '0';
            wait for WR_CLK_PERIOD / 2;
            wr_clk <= '1';
            wait for WR_CLK_PERIOD / 2;
        end loop;
    end process;
    process
    begin
        while true loop
            rd_clk <= '0';
            wait for RD_CLK_PERIOD / 2;
            rd_clk <= '1';
            wait for RD_CLK_PERIOD / 2;
        end loop;
    end process;

    process
    begin
        rst <= '1';
        wr_en <= '0';
        rd_en <= '0';
        wr_data <= (others => '0');
        
        wait for 100 ns;
        rst <= '0';
        wait for 20 ns;

        for i in 0 to FIFO_DEPTH+2 loop
            if full = '0' then
                wr_en <= '1';
                wr_data <= std_logic_vector(to_unsigned(i mod 256, DATA_WIDTH));
                wait until rising_edge(wr_clk);
                wr_en <= '0';
                wait until rising_edge(wr_clk);
            else
                wait until rising_edge(wr_clk);
            end if;
        end loop;

        wait for 200 ns;
        for i in 0 to FIFO_DEPTH+2 loop
            if empty = '0' then
                rd_en <= '1';
                wait until rising_edge(rd_clk);
                assert rd_data = std_logic_vector(to_unsigned(i mod 256, DATA_WIDTH))
                    report "Data mismatch at index " & integer'image(i) & 
                           ": expected " & integer'image(i mod 256) & 
                           ", got " & integer'image(to_integer(unsigned(rd_data)))
                    severity error;
                rd_en <= '0';
                wait until rising_edge(rd_clk);
            else
                wait until rising_edge(rd_clk);
            end if;
        end loop;
        wait;
    end process;

end architecture tb;