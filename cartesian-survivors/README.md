# Cartesian Survivors - Versão Aprimorada

O projeto **Cartesian Survivors** foi significativamente melhorado com novos sistemas inspirados em jogos do gênero *Survivor* e profundamente integrados ao tema do Plano Cartesiano!

---

### O que foi adicionado / melhorado nesta versão:
1. **HUD Completo & UI em Tempo Real (`GameUI.gd` / `UI.tscn`):**
   - Barra de HP e Barra de XP dinâmicas com indicador numérico.
   - Cronômetro de tempo de sobrevivência e contador de eliminações (*Kills*).
2. **Tela de Level-Up & Upgrades (`LevelUpPanel`):**
   - Ao subir de nível, o jogo pausa automaticamente e apresenta opções de melhoria aleatórias (Lápis HD, Compasso, Nutrição Cartesiana, etc.).
3. **Sistema de Colecionáveis e Gemas de XP (`ExperienceGem.gd` / `ExperienceGem.tscn`):**
   - Inimigos derrotados agora dropam gemas de experiência que são atraídas para o player conforme o raio de coleta (*Collection Radius*).
4. **Shader do Plano Cartesiano Aprimorado (`cartesian_grid.gdshader`):**
   - Destaca nitidamente o eixo $X$ (vermelho) e o eixo $Y$ (azul), além de uma malha quadriculada estilizada e marcadores na origem $(0,0)$.
5. **Polimento de Câmera & Efeitos:**
   - Efeito de *Screen Shake* ao receber dano, rotação suave (*tilt*) ao mover-se e ajuste dinâmico de zoom (*Dynamic Zoom Out*).

---

### Como Rodar no Godot 4:
1. Abra o **Godot Engine 4** (versão 4.0+).
2. Clique em **Import** e selecione `cartesian-survivors/project.godot`.
3. Pressione **F5** para jogar!
