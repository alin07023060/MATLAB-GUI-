function airy_liquid_gui()
% 圆孔夫琅禾费衍射（透镜焦平面艾里斑）GUI
% 目的研究折射率 n 对艾里斑第一暗环半径 r1 的影响（r1 ∝ 1/n）
% 设置了不同介质参数：水、乙醇、甘油
% 1) 右侧“r1 vs n”小窗口：拖动 n 时曲线上实时标点
% 2) 右侧嵌入参考图片（uiimage），默认读取同目录 setup.png（可改）
% 3) 参数水印自动叠加到右下角图片上（λ0、D、f、n、r1）
% 版本：2022A
% 兼容性修正：
% 旧版 MATLAB 不支持在构造函数里用 'Layout', struct('Row',...,'Column',...)
% 改为：先创建控件，再用 comp.Layout.Row/Column 赋值

    %% ------------------ 参数 ------------------
    st.lambda_nm = 532;      % 真空波长 (nm), 400–700
    st.D_mm      = 0.50;     % 圆孔直径 D (mm), 0.2–0.8
    st.f_mm      = 300;      % 焦距 f (mm), 200–500
    st.medium    = "Water";  % Water/Ethanol/Glycerol
    st.useDisp   = true;     % 是否使用色散 n(λ)
    st.n_manual  = 1.333;    % 手动 n（useDisp=false 时生效）
    st.showLog   = true;     % 对数显示（更易看环纹）

    % 参考图片路径（把你的图放到同目录，命名 setup.png；或改成你的文件名/绝对路径）
    imgPath = fullfile(fileparts(mfilename('fullpath')), 'setup.png');

    %% ------------------ 界面布局 ------------------
    fig = uifigure('Name','圆孔衍射(艾里斑) - 折射率影响GUI', 'Position',[80 80 1250 720]);

    % 总布局：上面图区 + 下面控制区
    gl = uigridlayout(fig,[2,3]);
    gl.RowHeight    = {'1x', 190};
    gl.ColumnWidth  = {'2.0x','1.3x','1.2x'};
    gl.Padding      = [10 10 10 10];
    gl.RowSpacing   = 10;
    gl.ColumnSpacing= 10;

    % 左：2D 艾里斑
    axImg = uiaxes(gl);
    axImg.Layout.Row = 1; axImg.Layout.Column = 1;
    title(axImg,'焦平面二维艾里斑（归一化强度）');
    xlabel(axImg,'x (μm)'); ylabel(axImg,'y (μm)');
    axis(axImg,'image');

    % 中：径向剖面
    axRad = uiaxes(gl);
    axRad.Layout.Row = 1; axRad.Layout.Column = 2;
    title(axRad,'径向剖面 I(r)');
    xlabel(axRad,'r (μm)'); ylabel(axRad,'归一化强度');
    grid(axRad,'on');

    % 右：上下两块（上：r1 vs n；下：嵌入图片）
    right = uigridlayout(gl,[2,1]);
    right.Layout.Row = 1; right.Layout.Column = 3;
    right.RowHeight = {'1x','1x'};
    right.ColumnWidth = {'1x'};
    right.RowSpacing = 10;
    right.Padding = [0 0 0 0];

    axR1N = uiaxes(right);
    axR1N.Layout.Row = 1; axR1N.Layout.Column = 1;
    title(axR1N,'r_1 vs n（拖动 n 实时标点）');
    xlabel(axR1N,'n'); ylabel(axR1N,'r_1 (μm)');
    grid(axR1N,'on');

    % 右下：参考图（默认画示意图，也可加载图片）
    imgPanel = uipanel(right,'Title','参考图（可选：加载图片 / 默认示意图）');
    imgPanel.Layout.Row = 2; imgPanel.Layout.Column = 1;

    imgGL = uigridlayout(imgPanel,[2,1]);
    imgGL.RowHeight = {28,'1x'};
    imgGL.Padding = [6 6 6 6];

    btnLoad = uibutton(imgGL,'Text','加载图片...', 'ButtonPushedFcn', @onLoadImage);
    btnLoad.Layout.Row = 1; btnLoad.Layout.Column = 1;

    axRef = uiaxes(imgGL);
    axRef.Layout.Row = 2; axRef.Layout.Column = 1;
    axis(axRef,'image'); axRef.XTick=[]; axRef.YTick=[];
    box(axRef,'on');

    % ---- 水印文本句柄（用于更新） ----
    overlayTextHandle = [];

    % 初始化：如果同目录有 setup.png 就加载，否则画默认示意图
    if exist(imgPath,'file')
        showImage(imgPath);
    else
        drawDefaultSchematic();
    end

    % --- 回调：选择图片并显示 ---
    function onLoadImage(~,~)
        [fn, fp] = uigetfile({'*.png;*.jpg;*.jpeg;*.bmp;*.tif;*.tiff','Image files'}, '选择要嵌入的图片');
        if isequal(fn,0); return; end
        showImage(fullfile(fp,fn));
        updateAll();   % 刷新全部（包括水印）
    end

    % --- 显示图片（不依赖图像处理工具箱） ---
    function showImage(fullname)
        try
            A = imread(fullname);
            cla(axRef);
            imagesc(axRef, A);
            axis(axRef,'image');
            axRef.XTick=[]; axRef.YTick=[];
            title(axRef, sprintf('已加载：%s', getFileNameOnly(fullname)), 'Interpreter','none');
        catch
            drawDefaultSchematic();
            title(axRef,'图片读取失败，已显示默认示意图');
        end
    end

    function s = getFileNameOnly(p)
        [~, name, ext] = fileparts(p);
        s = [name ext];
    end

    % --- 默认示意图：光阑-透镜-焦平面（无 png 也能看） ---
    function drawDefaultSchematic()
        cla(axRef); hold(axRef,'on');
        axis(axRef,[0 10 0 6]); axis(axRef,'ij');  % 让坐标更像“从左到右”
        axRef.XTick=[]; axRef.YTick=[];
        title(axRef,'默认光路示意图（无外部图片）');

        % 光阑（圆孔）
        rectangle(axRef,'Position',[1.2 2.2 0.2 1.6], 'EdgeColor','k','LineWidth',1.2);
        text(axRef,0.5,1.6,'光阑/圆孔','FontSize',10);

        % 透镜（简单画成双凸）
        t = linspace(0,pi,80);
        x1 = 4 + 0.25*cos(t);  y1 = 3 + 1.6*sin(t);
        x2 = 4 - 0.25*cos(t);  y2 = 3 + 1.6*sin(t);
        plot(axRef,x1,y1,'k','LineWidth',1.2);
        plot(axRef,x2,y2,'k','LineWidth',1.2);
        text(axRef,3.4,1.0,'透镜','FontSize',10);

        % 焦平面
        plot(axRef,[7.0 7.0],[0.7 5.3],'k--','LineWidth',1.2);
        text(axRef,7.1,1.0,'焦平面','FontSize',10);

        % 光束（示意：从光阑到透镜再到焦点）
        plot(axRef,[1.4 4],[3 2.2],'b-','LineWidth',1.1);
        plot(axRef,[1.4 4],[3 3.8],'b-','LineWidth',1.1);
        plot(axRef,[4 7],[2.2 3],'b-','LineWidth',1.1);
        plot(axRef,[4 7],[3.8 3],'b-','LineWidth',1.1);

        % 标注介质 n
        text(axRef,5.2,5.5,'介质折射率 n','FontSize',10);

        hold(axRef,'off');
    end

    %% ------------------ 控制区 ------------------
    ctrl = uipanel(gl,'Title','控制区（控制变量：一次只改一个量）');
    ctrl.Layout.Row = 2; ctrl.Layout.Column = [1 3];

    cgl = uigridlayout(ctrl,[5,6]);
    cgl.RowHeight   = {28,28,28,28,28};
    cgl.ColumnWidth = {120,'1x',90,120,'1x',120};
    cgl.Padding     = [10 10 10 10];
    cgl.RowSpacing  = 8;
    cgl.ColumnSpacing = 12;

    % 第1行：介质 + 色散 + 对数显示 + 激光预设
    labMed = uilabel(cgl,'Text','介质：','HorizontalAlignment','right');
    place(labMed,1,1);

    ddMed = uidropdown(cgl,'Items',{'Water','Ethanol','Glycerol'}, 'Value',char(st.medium));
    place(ddMed,1,2);

    cbDisp = uicheckbox(cgl,'Text','使用色散 n(λ)','Value',st.useDisp);
    place(cbDisp,1,3);

    cbLog  = uicheckbox(cgl,'Text','对数显示（看环纹）','Value',st.showLog);
    place(cbLog,1,4);

    labLaser = uilabel(cgl,'Text','激光预设：','HorizontalAlignment','right');
    place(labLaser,1,5);

    ddLaser = uidropdown(cgl,'Items',{'自定义','532 nm','632.8 nm'}, 'Value','532 nm');
    place(ddLaser,1,6);

    % 第2行：波长
    labLam = uilabel(cgl,'Text','波长 λ0 (nm)：','HorizontalAlignment','right');
    place(labLam,2,1);

    sLam = uislider(cgl,'Limits',[400 700],'Value',st.lambda_nm, ...
        'MajorTicks',[400 500 532 600 632.8 700]);
    place(sLam,2,2);

    lblLam = uilabel(cgl,'Text',sprintf('%.1f',st.lambda_nm));
    place(lblLam,2,3);

    % 第3行：孔径
    labD = uilabel(cgl,'Text','圆孔直径 D (mm)：','HorizontalAlignment','right');
    place(labD,3,1);

    sD = uislider(cgl,'Limits',[0.2 0.8],'Value',st.D_mm, 'MajorTicks',[0.2 0.4 0.6 0.8]);
    place(sD,3,2);

    lblD = uilabel(cgl,'Text',sprintf('%.3f',st.D_mm));
    place(lblD,3,3);

    % 第4行：焦距
    labF = uilabel(cgl,'Text','焦距 f (mm)：','HorizontalAlignment','right');
    place(labF,4,1);

    sF = uislider(cgl,'Limits',[200 500],'Value',st.f_mm, 'MajorTicks',[200 300 400 500]);
    place(sF,4,2);

    lblF = uilabel(cgl,'Text',sprintf('%.0f',st.f_mm));
    place(lblF,4,3);

    % 第5行：手动 n
    labN = uilabel(cgl,'Text','折射率 n（手动）：','HorizontalAlignment','right');
    place(labN,5,1);

    sN = uislider(cgl,'Limits',[1.30 1.50],'Value',st.n_manual, ...
        'MajorTicks',[1.30 1.35 1.40 1.45 1.50]);
    place(sN,5,2);

    lblN = uilabel(cgl,'Text',sprintf('%.4f',st.n_manual));
    place(lblN,5,3);

    % 右侧信息栏（跨行跨列）
    lblInfo = uilabel(cgl,'Text','', 'FontWeight','bold');
    place(lblInfo,2,4,4,3);
    lblInfo.VerticalAlignment = 'top';

    %% ------------------ 回调（拖动实时刷新） ------------------
    ddMed.ValueChangedFcn   = @(~,~) updateAll();
    cbDisp.ValueChangedFcn  = @(~,~) updateAll();
    cbLog.ValueChangedFcn   = @(~,~) updateAll();
    ddLaser.ValueChangedFcn = @(~,~) onLaserPreset();

    sLam.ValueChangingFcn = @(~,ev) onSliderChanging('lam', ev.Value);
    sD.ValueChangingFcn   = @(~,ev) onSliderChanging('D',   ev.Value);
    sF.ValueChangingFcn   = @(~,ev) onSliderChanging('f',   ev.Value);
    sN.ValueChangingFcn   = @(~,ev) onSliderChanging('n',   ev.Value);

    % 初始状态
    onLaserPreset(); % 内部会 updateAll()

    %% ============= 内部函数区 =============

    function onLaserPreset()
        switch ddLaser.Value
            case '532 nm'
                sLam.Value = 532; lblLam.Text = '532.0';
            case '632.8 nm'
                sLam.Value = 632.8; lblLam.Text = '632.8';
            otherwise
                % 自定义：不改
        end
        updateAll();
    end

    function onSliderChanging(which, val)
        switch which
            case 'lam'
                sLam.Value = val;
                lblLam.Text = sprintf('%.1f', val);
                ddLaser.Value = '自定义';
            case 'D'
                sD.Value = val;
                lblD.Text = sprintf('%.3f', val);
            case 'f'
                sF.Value = val;
                lblF.Text = sprintf('%.0f', val);
            case 'n'
                sN.Value = val;
                lblN.Text = sprintf('%.4f', val);
        end
        updateAll();
    end

    function updateAll()
        lambda_nm = sLam.Value;
        D_mm      = sD.Value;
        f_mm      = sF.Value;
        med       = string(ddMed.Value);
        useDisp   = cbDisp.Value;

        % n 的确定：色散 or 手动
        if useDisp
            n_eff = refrIndex(med, lambda_nm/1000);  % nm->um
            sN.Enable = 'off';
        else
            n_eff = sN.Value;
            sN.Enable = 'on';
        end

        % 换算
        lambda0_m = lambda_nm * 1e-9;
        D_m = D_mm * 1e-3;
        f_m = f_mm * 1e-3;

        % 第一暗环半径
        r1_m  = 1.22 * lambda0_m * f_m / (n_eff * D_m);
        r1_um = r1_m * 1e6;
        airyDiam_um = 2*r1_um;

        % -------- 1) 2D 艾里斑 --------
        half_um = max(60, 4*r1_um);
        N = 520;
        x_um = linspace(-half_um, half_um, N);
        [X, Y] = meshgrid(x_um, x_um);
        R_m = hypot(X,Y) * 1e-6;

        rho = (pi * n_eff * D_m / (lambda0_m * f_m)) .* R_m;
        I = airyI(rho);
        I = I ./ max(I(:));

        if cbLog.Value
            Img = log10(I + 1e-6);
        else
            Img = I;
        end

        imagesc(axImg, x_um, x_um, Img);
        axis(axImg,'image');
        axImg.YDir = 'normal';
        xlabel(axImg,'x (μm)'); ylabel(axImg,'y (μm)');
        title(axImg, sprintf('二维艾里斑 | %s | λ0=%.1f nm, D=%.3f mm, f=%.0f mm, n=%.5f', ...
            med, lambda_nm, D_mm, f_mm, n_eff));

        hold(axImg,'on');
        th = linspace(0,2*pi,400);
        plot(axImg, r1_um*cos(th), r1_um*sin(th), 'w--', 'LineWidth', 1.2);
        hold(axImg,'off');

        % -------- 2) 径向剖面 --------
        r_um = linspace(0, half_um, 2000);
        rho1 = (pi * n_eff * D_m / (lambda0_m * f_m)) .* (r_um*1e-6);
        I1 = airyI(rho1);
        I1 = I1./max(I1);

        plot(axRad, r_um, I1, 'LineWidth', 1.3);
        grid(axRad,'on');
        xlim(axRad,[0 half_um]);
        ylim(axRad,[0 1.05]);
        hold(axRad,'on');
        xline(axRad, r1_um, 'r--', 'LineWidth', 1.2);
        hold(axRad,'off');
        title(axRad,'径向剖面 I(r)（归一化）');
        xlabel(axRad,'r (μm)'); ylabel(axRad,'I(r)');

        % -------- 3) r1 vs n（曲线 + 当前点）--------
        nMin = sN.Limits(1);
        nMax = sN.Limits(2);
        nVec = linspace(nMin, nMax, 300);

        r1Vec_um = 1.22 * (lambda0_m) * (f_m) ./ (nVec * D_m) * 1e6;

        plot(axR1N, nVec, r1Vec_um, 'LineWidth', 1.3);
        hold(axR1N,'on');
        plot(axR1N, n_eff, r1_um, 'ro', 'MarkerSize', 7, 'LineWidth', 1.5);
        hold(axR1N,'off');
        grid(axR1N,'on');
        xlim(axR1N,[nMin nMax]);

        yMin = min(r1Vec_um); yMax = max(r1Vec_um);
        pad = 0.06*(yMax - yMin + eps);
        ylim(axR1N,[yMin-pad, yMax+pad]);

        title(axR1N,'r_1 vs n（红点=当前）');
        xlabel(axR1N,'n'); ylabel(axR1N,'r_1 (μm)');

        % -------- 信息文字（强调 1/n）--------
        lambda_in_medium_nm = lambda_nm / n_eff;
        NA = n_eff * (D_m/2) / f_m; % 近轴 NA

        lblInfo.Text = sprintf([ ...
            '当前模式：%s\n' ...
            '介质：%s\n' ...
            'n = %.6f\n' ...
            '介质中波长 λ=λ0/n = %.2f nm\n' ...
            'r1 = 1.22*λ0*f/(n*D) = %.2f μm\n' ...
            '直径 2r1 = %.2f μm\n' ...
            'NA≈n*(D/2)/f = %.4f\n' ...
            '结论：在 λ0、D、f 不变时，r1 ∝ 1/n（n↑→斑变小）\n' ...
            ], ...
            ternary(useDisp,'色散 n(λ)','手动 n'), med, n_eff, ...
            lambda_in_medium_nm, r1_um, airyDiam_um, NA);

        % -------- 4) 更新右下角水印（叠加参数）--------
        drawOverlayText(lambda_nm, D_mm, f_mm, n_eff, r1_um);
    end

    %% ----------- 水印叠加函数 -----------
    function drawOverlayText(lambda_nm, D_mm, f_mm, n_eff, r1_um)
        % 删除旧水印（如果有）
        if ~isempty(overlayTextHandle) && ishandle(overlayTextHandle)
            delete(overlayTextHandle);
        end
        % 生成参数字符串
        str = sprintf('λ0=%.1f nm  D=%.3f mm  f=%.0f mm  n=%.5f  r1=%.2f μm', ...
            lambda_nm, D_mm, f_mm, n_eff, r1_um);
        % 在 axes 左上角添加文本（归一化坐标，白底黑字加黑框）
        overlayTextHandle = text(axRef, 0.02, 0.98, str, ...
            'Units','normalized', ...
            'VerticalAlignment','top', ...
            'HorizontalAlignment','left', ...
            'BackgroundColor','white', ...
            'EdgeColor','black', ...
            'Color','black', ...
            'FontSize', 10, ...
            'FontWeight','bold');
    end

end

%% ----------- 放置控件到 GridLayout（兼容写法）-----------
function place(comp, r, c, rs, cs)
% comp.Layout.Row/Column 在旧版也可用；支持跨行/跨列
    if nargin < 4, rs = 1; end
    if nargin < 5, cs = 1; end
    if rs == 1
        comp.Layout.Row = r;
    else
        comp.Layout.Row = [r, r+rs-1];
    end
    if cs == 1
        comp.Layout.Column = c;
    else
        comp.Layout.Column = [c, c+cs-1];
    end
end

%% ----------- 艾里强度：I = [2*J1(rho)/rho]^2，处理 rho=0 -----------
function I = airyI(rho)
    I = zeros(size(rho));
    mask0 = abs(rho) < 1e-12;
    I(mask0) = 1;
    rr = rho(~mask0);
    I(~mask0) = (2*besselj(1, rr)./rr).^2;
end

%% ----------- 折射率模型：输入波长单位 μm（真空波长）-----------
function n = refrIndex(med, lam_um)
% 水：Sellmeier-like（可见光范围适用）
% 乙醇/甘油：Cauchy-like

    switch string(med)
        case "Water"
            l2 = lam_um.^2;
            B1 = 5.666959820e-1; C1 = 5.084151894e-3;
            B2 = 1.731900098e-1; C2 = 1.818488474e-2;
            B3 = 2.095951857e-2; C3 = 2.625439472e-2;
            B4 = 1.125228406e-1; C4 = 1.073842352e1;
            n2 = 1 + (B1*l2)./(l2-C1) + (B2*l2)./(l2-C2) + (B3*l2)./(l2-C3) + (B4*l2)./(l2-C4);
            n = sqrt(n2);

        case "Ethanol"
            n = 1.35265 + 0.00306./(lam_um.^2) + 0.00002./(lam_um.^4);

        case "Glycerol"
            n = 1.45797 + 0.00598./(lam_um.^2) - 0.00036./(lam_um.^4);

        otherwise
            n = 1.33;
    end
end

%% ----------- 三目工具 -----------
function out = ternary(cond, a, b)
    if cond, out = a; else, out = b; end
end