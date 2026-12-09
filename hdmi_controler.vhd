library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity hdmi_controler is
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
        -- Horloge et reset 
        i_clk          : in  std_logic;
        i_rst_n        : in  std_logic;

        -- Signaux de contrôle du composant ADV7513
        o_hdmi_hs      : out std_logic;
        o_hdmi_vs      : out std_logic;
        o_hdmi_de      : out std_logic;

        -- Signaux à destination du circuit générant les pixels
        o_pixel_en     : out std_logic;
        o_pixel_address: out natural;
        o_x_counter    : out natural;
        o_y_counter    : out natural
    );
end hdmi_controler;

architecture Behavioral of hdmi_controler is

    -- Constantes de synchronisation horizontale
    constant h_start : positive := h_sync + h_fp;
    constant h_end   : positive := h_start + h_res;
    constant h_total : positive := h_end + h_bp;

    -- Constantes de synchronisation verticale
    constant v_start : positive := v_sync + v_fp;
    constant v_end   : positive := v_start + v_res;
    constant v_total : positive := v_end + v_bp;

    -- registres internes horizontaux
    signal r_h_count   : natural := 0;
    signal r_h_active  : std_logic := '0';

    -- registres internes verticaux
    signal r_v_count   : natural := 0;
    signal r_v_active  : std_logic := '0';

begin
    -- Process horizontal
    process(i_clk, i_rst_n)
    begin
        if i_rst_n = '0' then
            r_h_count   <= 0;
            o_hdmi_hs   <= '1';
            r_h_active  <= '0';
        elsif rising_edge(i_clk) then
            if r_h_count = h_total then
                r_h_count <= 0;
            else
                r_h_count <= r_h_count + 1;
            end if;

            if r_h_count < h_sync then
                o_hdmi_hs <= '0';
            else
                o_hdmi_hs <= '1';
            end if;

            if r_h_count = h_start then
                r_h_active <= '1';
            elsif r_h_count = h_end then
                r_h_active <= '0';
            end if;
        end if;
    end process;

    process(i_clk, i_rst_n)
    begin
        if i_rst_n = '0' then
            r_v_count  <= 0;
            o_hdmi_vs  <= '1';
            r_v_active <= '0';
        elsif rising_edge(i_clk) then
            if r_h_count = h_total then
                if r_v_count = v_total then
                    r_v_count <= 0;
                else
                    r_v_count <= r_v_count + 1;
                end if;
            end if;

            if r_v_count < v_sync then
                o_hdmi_vs <= '0';
            else
                o_hdmi_vs <= '1';
            end if;

            if r_v_count = v_start then
                r_v_active <= '1';
            elsif r_v_count = v_end then
                r_v_active <= '0';
            end if;
        end if;
    end process;

    o_hdmi_de  <= r_h_active and r_v_active;
    o_pixel_en <= r_h_active and r_v_active;

    o_x_counter <= r_h_count - h_start when (r_h_active = '1') else 0;
    o_y_counter <= r_v_count - v_start when (r_v_active = '1') else 0;

    o_pixel_address <= ( (r_v_count - v_start) * h_res + (r_h_count - h_start) ) 
                        when (r_h_active = '1' and r_v_active = '1') else 0;
    
end Behavioral;