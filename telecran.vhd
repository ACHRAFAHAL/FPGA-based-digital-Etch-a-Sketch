library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library pll;
use pll.all;

entity telecran is
    port (
        -- FPGA
        i_clk_50: in std_logic;

        -- HDMI
        io_hdmi_i2c_scl       : inout std_logic;
        io_hdmi_i2c_sda       : inout std_logic;
        o_hdmi_tx_clk        : out std_logic;
        o_hdmi_tx_d          : out std_logic_vector(23 downto 0);
        o_hdmi_tx_de         : out std_logic;
        o_hdmi_tx_hs         : out std_logic;
        i_hdmi_tx_int        : in std_logic;
        o_hdmi_tx_vs         : out std_logic;

        -- KEYs
        i_rst_n : in std_logic;
          
        -- LEDs
        o_leds : out std_logic_vector(9 downto 0);
        o_de10_leds : out std_logic_vector(7 downto 0);

        -- Coder
        i_left_ch_a : in std_logic;
        i_left_ch_b : in std_logic;
        i_left_pb : in std_logic;
        i_right_ch_a : in std_logic;
        i_right_ch_b : in std_logic;
        i_right_pb : in std_logic
    );
end entity telecran;

architecture rtl of telecran is
    component I2C_HDMI_Config 
        port (
            iCLK : in std_logic;
            iRST_N : in std_logic;
            I2C_SCLK : out std_logic;
            I2C_SDAT : inout std_logic;
            HDMI_TX_INT  : in std_logic
        );
     end component;
     
    component pll 
        port (
            refclk : in std_logic;
            rst : in std_logic;
            outclk_0 : out std_logic;
            locked : out std_logic
        );
    end component;
    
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

    component hdmi_controler
        generic (
            h_res   : positive := 720;
            v_res   : positive := 480;
            h_sync  : positive := 61;
            h_fp    : positive := 58;
            h_bp    : positive := 18;
            v_sync  : positive := 5;
            v_fp    : positive := 30;
            v_bp    : positive := 9
        );
        port (
            i_clk           : in  std_logic;
            i_rst_n         : in  std_logic;
            o_hdmi_hs       : out std_logic;
            o_hdmi_vs       : out std_logic;
            o_hdmi_de       : out std_logic;
            o_pixel_en      : out std_logic;
            o_pixel_address : out natural;
            o_x_counter     : out natural;
            o_y_counter     : out natural
        );
    end component;
    
    component dpram
        generic (
            mem_size    : natural := 720 * 480;
            data_width  : natural := 8
        );
        port (   
            i_clk_a     : in std_logic;
            i_clk_b     : in std_logic;
            i_data_a    : in std_logic_vector(data_width-1 downto 0);
            i_data_b    : in std_logic_vector(data_width-1 downto 0);
            i_addr_a    : in natural range 0 to mem_size-1;
            i_addr_b    : in natural range 0 to mem_size-1;
            i_we_a      : in std_logic := '1';
            i_we_b      : in std_logic := '1';
            o_q_a       : out std_logic_vector(data_width-1 downto 0);
            o_q_b       : out std_logic_vector(data_width-1 downto 0)
        );
    end component;

    constant h_res : natural := 720;
    constant v_res : natural := 480;

    signal s_clk_27 : std_logic;
    signal s_rst_n : std_logic;	
    
    constant CLK_DIV_VALUE : natural := 50000; 
    signal s_clk_div_counter : natural range 0 to CLK_DIV_VALUE-1 := 0;
    signal s_clk_div : std_logic := '0';
    
    -- Encoder signals
    signal s_left_count  : std_logic_vector(9 downto 0);
    signal s_right_count : std_logic_vector(7 downto 0);
    
    -- HDMI signals
    signal s_x_counter : natural;
    signal s_y_counter : natural;
    signal s_pixel_address : natural;
    signal s_de : std_logic;  
    
    -- DPRAM signals
    signal s_fb_addr_a : natural range 0 to h_res*v_res-1;  
    signal s_fb_addr_b : natural range 0 to h_res*v_res-1;  
    signal s_fb_data_in : std_logic_vector(7 downto 0);     
    signal s_fb_data_out : std_logic_vector(7 downto 0);    
    signal s_fb_we : std_logic;
    
    -- Track positions
    signal prev_x : natural range 0 to h_res-1 := 0;
    signal prev_y : natural range 0 to v_res-1 := 0;
    
    -- Clear screen 
    type t_clear_state is (IDLE, CLEARING, DONE);
    signal s_clear_state : t_clear_state := IDLE;
    signal s_clear_addr : natural range 0 to h_res*v_res-1 := 0;
    
    -- Button debouncing
    signal s_left_pb_sync : std_logic := '1';
    signal s_left_pb_prev : std_logic := '1';
    signal s_clear_request : std_logic := '0';
    
    -- Cursor position
    signal s_cursor_x  : natural;
    signal s_cursor_y  : natural;
    
begin
    o_leds <= s_left_count;
    o_de10_leds <= s_right_count;
    
    o_hdmi_tx_clk <= s_clk_27;

    -- Clock divider pour encoders
    process(i_clk_50, s_rst_n)
    begin
        if s_rst_n = '0' then
            s_clk_div_counter <= 0;
            s_clk_div <= '0';
        elsif rising_edge(i_clk_50) then
            if s_clk_div_counter = CLK_DIV_VALUE-1 then
                s_clk_div_counter <= 0;
                s_clk_div <= not s_clk_div;
            else
                s_clk_div_counter <= s_clk_div_counter + 1;
            end if;
        end if;
    end process;

    -- Button debouncing and edge detection for clear
    process(i_clk_50, s_rst_n)
    begin
        if s_rst_n = '0' then
            s_left_pb_sync <= '1';
            s_left_pb_prev <= '1';
            s_clear_request <= '0';
        elsif rising_edge(i_clk_50) then
            s_left_pb_sync <= i_left_pb;
            s_left_pb_prev <= s_left_pb_sync;
            
            -- Detect falling edge (button press)
            if s_left_pb_prev = '1' and s_left_pb_sync = '0' then
                s_clear_request <= '1';
            elsif s_clear_state = CLEARING then
                s_clear_request <= '0';
            end if;
        end if;
    end process;

    -- Clear screen state machine
    process(i_clk_50, s_rst_n)
    begin
        if s_rst_n = '0' then
            s_clear_state <= IDLE;
            s_clear_addr <= 0;
        elsif rising_edge(i_clk_50) then
            case s_clear_state is
                when IDLE =>
                    if s_clear_request = '1' then
                        s_clear_state <= CLEARING;
                        s_clear_addr <= 0;
                    end if;
                
                when CLEARING =>
                    if s_clear_addr < (h_res * v_res - 1) then
                        s_clear_addr <= s_clear_addr + 1;
                    else
                        s_clear_state <= DONE;
                    end if;
                
                when DONE =>
                    s_clear_state <= IDLE;
            end case;
        end if;
    end process;


    process(i_clk_50)
        variable v_x_pos : natural range 0 to h_res-1;
        variable v_y_pos : natural range 0 to v_res-1;
    begin
        if rising_edge(i_clk_50) then
            if s_clear_state = CLEARING then
                -- Clear
                s_fb_we <= '1';
                s_fb_data_in <= x"00";
                s_fb_addr_a <= s_clear_addr;
            else
                -- Normal
                v_x_pos := to_integer(unsigned(s_left_count)) mod h_res;
                v_y_pos := to_integer(unsigned(s_right_count)) mod v_res;
                
                if (v_x_pos /= prev_x) or (v_y_pos /= prev_y) then
                    s_fb_we <= '1'; 
                    s_fb_data_in <= x"FF";
                    s_fb_addr_a <= v_y_pos * h_res + v_x_pos;
                    prev_x <= v_x_pos;
                    prev_y <= v_y_pos;
                else
                    s_fb_we <= '0';
                end if;
            end if;
        end if;
    end process;
    
    
    s_fb_addr_b <= s_pixel_address;
    
    -- Display pixel 
    o_hdmi_tx_de <= s_de;
    o_hdmi_tx_d <= x"FFFFFF" when s_de = '1' and s_fb_data_out /= x"00" else x"000000";
    

    pll0 : component pll 
        port map (
            refclk => i_clk_50,
            rst => not(i_rst_n),
            outclk_0 => s_clk_27,
            locked => s_rst_n
        );


    I2C_HDMI_Config0 : component I2C_HDMI_Config 
        port map (
            iCLK => i_clk_50,
            iRST_N => i_rst_n,
            I2C_SCLK => io_hdmi_i2c_scl,
            I2C_SDAT => io_hdmi_i2c_sda,
            HDMI_TX_INT => i_hdmi_tx_int
     );
     
    hdmi_ctrl : component hdmi_controler
        generic map (
            h_res  => 720,
            v_res  => 480,
            h_sync => 61,
            h_fp   => 58,
            h_bp   => 18,
            v_sync => 5,
            v_fp   => 30,
            v_bp   => 9
        )
        port map (
            i_clk           => s_clk_27,
            i_rst_n         => s_rst_n,
            o_hdmi_hs       => o_hdmi_tx_hs,
            o_hdmi_vs       => o_hdmi_tx_vs,
            o_hdmi_de       => s_de,
            o_pixel_en      => open,
            o_pixel_address => s_pixel_address,
            o_x_counter     => s_x_counter,
            o_y_counter     => s_y_counter
        );
     
    -- Dual Port RAM
    framebuffer : component dpram
        generic map (
            mem_size   => h_res * v_res,  
            data_width => 8         
        )
        port map (
            -- Port A
            i_clk_a    => i_clk_50,
            i_addr_a   => s_fb_addr_a,
            i_data_a   => s_fb_data_in,
            i_we_a     => s_fb_we,
            o_q_a      => open,       
            
            -- Port B
            i_clk_b    => s_clk_27,
            i_addr_b   => s_fb_addr_b,
            i_data_b   => (others => '0'),
            i_we_b     => '0',   
            o_q_b      => s_fb_data_out
        );

    left_encoder : component encoder_handler
        generic map (
            G_COUNTER_WIDTH => 10
        )
        port map (
            i_clk   => s_clk_div,
            i_rst_n => s_rst_n,
            i_ch_a  => i_left_ch_a,
            i_ch_b  => i_left_ch_b,
            o_count => s_left_count
        );
        

    right_encoder : component encoder_handler
        generic map (
            G_COUNTER_WIDTH => 8
        )
        port map (
            i_clk   => s_clk_div,
            i_rst_n => s_rst_n,
            i_ch_a  => i_right_ch_a,
            i_ch_b  => i_right_ch_b,
            o_count => s_right_count
        );
        
end architecture rtl;
