library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity encoder_handler is
    generic (
        G_COUNTER_WIDTH : natural := 10  -- Configurable 
    );
    port (
        i_clk   : in  std_logic;
        i_rst_n : in  std_logic;
        i_ch_a  : in  std_logic;  -- Encoder channel A
        i_ch_b  : in  std_logic;  -- Encoder channel B
        o_count : out std_logic_vector(G_COUNTER_WIDTH-1 downto 0)
    );
end entity encoder_handler;

architecture rtl of encoder_handler is
    -- Registers to store current and previous states
    signal r_ch_a_sync    : std_logic := '0';
    signal r_ch_a_delayed : std_logic := '0';
    signal r_ch_b_sync    : std_logic := '0';
    signal r_ch_b_delayed : std_logic := '0';
    
    -- Edge detection signals
    signal s_ch_a_rising  : std_logic;
    signal s_ch_a_falling : std_logic;
    signal s_ch_b_rising  : std_logic;
    signal s_ch_b_falling : std_logic;
    
    -- Counter register
    signal r_counter : unsigned(G_COUNTER_WIDTH-1 downto 0) := (others => '0');
    
begin
    -- Synchronize and detect edges
    process(i_clk, i_rst_n)
    begin
        if i_rst_n = '0' then
            r_ch_a_sync    <= '0';
            r_ch_a_delayed <= '0';
            r_ch_b_sync    <= '0';
            r_ch_b_delayed <= '0';
            r_counter      <= (others => '0');
            
        elsif rising_edge(i_clk) then
            -- Synchronize inputs (first flip-flop)
            r_ch_a_sync <= i_ch_a;
            r_ch_b_sync <= i_ch_b;
            
            -- Delay by one clock cycle (second flip-flop)
            r_ch_a_delayed <= r_ch_a_sync;
            r_ch_b_delayed <= r_ch_b_sync;
            
            -- Increment/Decrement counter based on encoder conditions
            
            -- Increment conditions:
            -- 1. Rising edge on A and B at low state
            if s_ch_a_rising = '1' and r_ch_b_sync = '0' then
                r_counter <= r_counter + 1;
            
            -- 2. Falling edge on A and B at high state
            elsif s_ch_a_falling = '1' and r_ch_b_sync = '1' then
                r_counter <= r_counter + 1;
            
            -- Decrement conditions:
            -- 3. Rising edge on B and A at low state
            elsif s_ch_b_rising = '1' and r_ch_a_sync = '0' then
                r_counter <= r_counter - 1;
            
            -- 4. Falling edge on B and A at high state
            elsif s_ch_b_falling = '1' and r_ch_a_sync = '1' then
                r_counter <= r_counter - 1;
            end if;
        end if;
    end process;
    
    -- Edge detection logic (the "???" block from the diagram)
    -- Rising edge: current = '1' AND previous = '0'
    s_ch_a_rising  <= r_ch_a_sync and not r_ch_a_delayed;
    s_ch_b_rising  <= r_ch_b_sync and not r_ch_b_delayed;
    
    -- Falling edge: current = '0' AND previous = '1'
    s_ch_a_falling <= not r_ch_a_sync and r_ch_a_delayed;
    s_ch_b_falling <= not r_ch_b_sync and r_ch_b_delayed;
    
    -- Output
    o_count <= std_logic_vector(r_counter);
    
end architecture rtl;
