library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity async_fifo is
    generic (
        DATA_WIDTH : integer := 8;   
        FIFO_DEPTH : integer := 16   
    );
    port (
        wr_clk  : in  std_logic;                        
        rd_clk  : in  std_logic;                       
        rst     : in  std_logic;                        
        wr_en   : in  std_logic;                       
        wr_data : in  std_logic_vector(DATA_WIDTH-1 downto 0); 
        rd_en   : in  std_logic;                       
        rd_data : out std_logic_vector(DATA_WIDTH-1 downto 0); 
        full    : out std_logic;                     
        empty   : out std_logic                         
    );
end entity async_fifo;

architecture rtl of async_fifo is
    constant ADDR_WIDTH : integer := 4; 
    constant PTR_WIDTH  : integer := ADDR_WIDTH + 1; 

    type mem_type is array (0 to FIFO_DEPTH-1) of std_logic_vector(DATA_WIDTH-1 downto 0);
    signal mem : mem_type;

    signal b_wptr, b_rptr : std_logic_vector(PTR_WIDTH-1 downto 0); 
    signal g_wptr, g_rptr : std_logic_vector(PTR_WIDTH-1 downto 0); 
    signal g_rptr_sync1, g_rptr_sync2 : std_logic_vector(PTR_WIDTH-1 downto 0); 
    signal g_wptr_sync1, g_wptr_sync2 : std_logic_vector(PTR_WIDTH-1 downto 0); 
    signal b_rptr_sync, b_wptr_sync : std_logic_vector(PTR_WIDTH-1 downto 0);  

    signal full_int, empty_int : std_logic;

    function bin2gray(b : std_logic_vector) return std_logic_vector is
    begin
        return b xor ('0' & b(b'left downto b'right+1));
    end function;

    function gray2bin(g : std_logic_vector) return std_logic_vector is
        variable b : std_logic_vector(g'range);
    begin
        b(g'left) := g(g'left);
        for i in g'left-1 downto 0 loop
            b(i) := b(i+1) xor g(i);
        end loop;
        return b;
    end function;

begin
    g_wptr <= bin2gray(b_wptr);          
    g_rptr <= bin2gray(b_rptr);          
    b_rptr_sync <= gray2bin(g_rptr_sync2); 
    b_wptr_sync <= gray2bin(g_wptr_sync2); 

    full_int <= '1' when (b_wptr(PTR_WIDTH-1) /= b_rptr_sync(PTR_WIDTH-1)) and 
                         (b_wptr(PTR_WIDTH-2 downto 0) = b_rptr_sync(PTR_WIDTH-2 downto 0)) else '0';
    
    empty_int <= '1' when b_rptr = b_wptr_sync else '0';

    rd_data <= mem(to_integer(unsigned(b_rptr(ADDR_WIDTH-1 downto 0))));

    process(wr_clk, rst)
    begin
        if rst = '1' then
            b_wptr <= (others => '0');
            g_rptr_sync1 <= (others => '0');
            g_rptr_sync2 <= (others => '0');
        elsif rising_edge(wr_clk) then
            g_rptr_sync1 <= g_rptr;
            g_rptr_sync2 <= g_rptr_sync1;
            if wr_en = '1' and full_int = '0' then
                mem(to_integer(unsigned(b_wptr(ADDR_WIDTH-1 downto 0)))) <= wr_data;
                b_wptr <= std_logic_vector(unsigned(b_wptr) + 1);
            end if;
        end if;
    end process;

    process(rd_clk, rst)
    begin
        if rst = '1' then
            b_rptr <= (others => '0');
            g_wptr_sync1 <= (others => '0');
            g_wptr_sync2 <= (others => '0');
        elsif rising_edge(rd_clk) then
            g_wptr_sync1 <= g_wptr;
            g_wptr_sync2 <= g_wptr_sync1;

            if rd_en = '1' and empty_int = '0' then
                b_rptr <= std_logic_vector(unsigned(b_rptr) + 1);
            end if;
        end if;
    end process;

    full <= full_int;
    empty <= empty_int;

end architecture rtl;