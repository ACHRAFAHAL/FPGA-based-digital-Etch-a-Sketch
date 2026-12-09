library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity encoder_handler_tb is
end entity encoder_handler_tb;

architecture sim of encoder_handler_tb is
    -- Component declaration
    component encoder_handler
        generic (
            G_COUNTER_WIDTH : natural := 10
        );
        port (
            i_clk   : in  std_logic;
            i_rst_n : in  std_logic;
            i_ch_a  : in  std_logic;
            i_ch_b  : in  std_logic;
            o_count : out std_logic_vector(G_COUNTER_WIDTH-1 downto 0)
        );
    end component;
    
    -- Constants
    constant C_CLK_PERIOD : time := 20 ns;  -- 50 MHz clock
    constant C_COUNTER_WIDTH : natural := 10;
    
    -- Signals
    signal s_clk   : std_logic := '0';
    signal s_rst_n : std_logic := '0';
    signal s_ch_a  : std_logic := '0';
    signal s_ch_b  : std_logic := '0';
    signal s_count : std_logic_vector(C_COUNTER_WIDTH-1 downto 0);
    
    -- Control signal for simulation
    signal s_sim_done : boolean := false;
    
begin
    -- Clock generation
    p_clk : process
    begin
        while not s_sim_done loop
            s_clk <= '0';
            wait for C_CLK_PERIOD / 2;
            s_clk <= '1';
            wait for C_CLK_PERIOD / 2;
        end loop;
        wait;
    end process p_clk;
    
    -- DUT instantiation
    dut : component encoder_handler
        generic map (
            G_COUNTER_WIDTH => C_COUNTER_WIDTH
        )
        port map (
            i_clk   => s_clk,
            i_rst_n => s_rst_n,
            i_ch_a  => s_ch_a,
            i_ch_b  => s_ch_b,
            o_count => s_count
        );
    
    p_stimulus : process
        -- Procedure to simulate clockwise rotation (increment)
        -- Quadrature sequence: (A,B) = (0,0) -> (1,0) -> (1,1) -> (0,1) -> (0,0)
        procedure rotate_clockwise(count : natural) is
        begin
            for i in 1 to count loop
                -- State 1: A=0, B=0
                s_ch_a <= '0';
                s_ch_b <= '0';
                wait for 100 ns;
                
                -- State 2: A=1, B=0 (rising edge on A with B low -> increment)
                s_ch_a <= '1';
                s_ch_b <= '0';
                wait for 100 ns;
                
                -- State 3: A=1, B=1
                s_ch_a <= '1';
                s_ch_b <= '1';
                wait for 100 ns;
                
                -- State 4: A=0, B=1 (falling edge on A with B high -> increment)
                s_ch_a <= '0';
                s_ch_b <= '1';
                wait for 100 ns;
            end loop;
        end procedure;
        
        -- Procedure to simulate counter-clockwise rotation (decrement)
        -- Quadrature sequence: (A,B) = (0,0) -> (0,1) -> (1,1) -> (1,0) -> (0,0)
        procedure rotate_counterclockwise(count : natural) is
        begin
            for i in 1 to count loop
                -- State 1: A=0, B=0
                s_ch_a <= '0';
                s_ch_b <= '0';
                wait for 100 ns;
                
                -- State 2: A=0, B=1 (rising edge on B with A low -> decrement)
                s_ch_a <= '0';
                s_ch_b <= '1';
                wait for 100 ns;
                
                -- State 3: A=1, B=1
                s_ch_a <= '1';
                s_ch_b <= '1';
                wait for 100 ns;
                
                -- State 4: A=1, B=0 (falling edge on B with A high -> decrement)
                s_ch_a <= '1';
                s_ch_b <= '0';
                wait for 100 ns;
            end loop;
        end procedure;
        
    begin
        -- Initial state
        s_ch_a <= '0';
        s_ch_b <= '0';
        
        -- Reset
        report "Starting simulation - Reset phase";
        s_rst_n <= '0';
        wait for 200 ns;
        s_rst_n <= '1';
        wait for 100 ns;
        
        -- Test 1: Rotate clockwise (increment)
        report "Test 1: Rotating clockwise (should increment)";
        rotate_clockwise(5);
        wait for 200 ns;
        assert unsigned(s_count) = 10 
            report "ERROR: Expected count=10 after 5 clockwise rotations, got " & integer'image(to_integer(unsigned(s_count)))
            severity error;
        
        -- Test 2: Rotate counter-clockwise (decrement)
        report "Test 2: Rotating counter-clockwise (should decrement)";
        rotate_counterclockwise(3);
        wait for 200 ns;
        assert unsigned(s_count) = 4 
            report "ERROR: Expected count=4 after 3 counter-clockwise rotations, got " & integer'image(to_integer(unsigned(s_count)))
            severity error;
        
        -- Test 3: More clockwise rotations
        report "Test 3: More clockwise rotations";
        rotate_clockwise(10);
        wait for 200 ns;
        assert unsigned(s_count) = 24 
            report "ERROR: Expected count=24, got " & integer'image(to_integer(unsigned(s_count)))
            severity error;
        
        -- Test 4: Test wraparound (for 10-bit counter)
        report "Test 4: Testing wraparound";
        rotate_clockwise(1000);  -- Should wrap around
        wait for 200 ns;
        
        -- Test 5: Counter-clockwise near zero
        report "Test 5: Testing underflow";
        s_rst_n <= '0';
        wait for 100 ns;
        s_rst_n <= '1';
        wait for 100 ns;
        rotate_counterclockwise(2);  -- Should wrap to high values
        wait for 200 ns;
        
        -- End simulation
        report "Simulation complete!";
        s_sim_done <= true;
        wait;
    end process p_stimulus;
    
    -- Monitor process to display counter value changes
    p_monitor : process(s_clk)
        variable v_old_count : unsigned(C_COUNTER_WIDTH-1 downto 0) := (others => '0');
    begin
        if rising_edge(s_clk) then
            if unsigned(s_count) /= v_old_count then
                report "Counter changed: " & integer'image(to_integer(unsigned(s_count)));
                v_old_count := unsigned(s_count);
            end if;
        end if;
    end process p_monitor;
    
end architecture sim;
