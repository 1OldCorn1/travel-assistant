import { router } from '@kit.ArkUI';
import { MapComponent, mapCommon, map, site } from '@kit.MapKit';
import { AsyncCallback, BusinessError } from '@kit.BasicServicesKit';
import { CommonHeader } from '../common/CommonHeader';
import { AppStyle } from '../common/AppStyle';
import { RouteItem } from '../common/RouteDatabase';

@Entry
@Component
struct RouteMapPage {
  @State route: RouteItem | null = null;
  @State ready: boolean = false;
  @State mapOptions: mapCommon.MapOptions | undefined = undefined;   // 【改】必须有默认值
  private mapController?: map.MapComponentController;
  private callback?: AsyncCallback<map.MapComponentController>;

  async aboutToAppear(): Promise<void> {
    const params = router.getParams() as Record<string, RouteItem>;
    if (params !== null && params['route'] !== undefined) {
      this.route = params['route'];
    }
    // 先把地名转成坐标（地理编码，需联网）
    const pts: mapCommon.LatLng[] = await this.geocodePoints();
    const center: mapCommon.LatLng = pts.length > 0
      ? pts[0]
      : { latitude: 39.9042, longitude: 116.4074 };   // 兜底：北京
    this.mapOptions = {
      position: { target: center, zoom: 12 }
    };
    this.callback = async (err: BusinessError, mapController: map.MapComponentController) => {
      if (!err) {
        this.mapController = mapController;
        await this.draw(pts);
      }
    };
    this.ready = true;
  }

  // 起点 + 途径地点 + 终点，逐个做正地理编码
  private async geocodePoints(): Promise<mapCommon.LatLng[]> {
    const pts: mapCommon.LatLng[] = [];
    if (this.route === null) {
      return pts;
    }
    const names: string[] = [];
    if (this.route!.from.trim() !== '') {
      names.push(this.route!.from.trim());
    }
    const waypoints: string[] = this.route!.waypoints.split(',');
    for (const w of waypoints) {
      if (w.trim() !== '') {
        names.push(w.trim());
      }
    }
    if (this.route!.to.trim() !== '') {
      names.push(this.route!.to.trim());
    }
    for (const name of names) {
      try {
        const params: site.GeocodeParams = { query: name, language: 'zh' };
        const result: site.GeocodeResult = await site.geocode(params);
        if (result.sites !== undefined && result.sites.length > 0) {
          const loc = result.sites[0].location;
          if (loc !== undefined) {
            pts.push({ latitude: loc.latitude, longitude: loc.longitude });
          }
        }
      } catch (err) {
        // 某个地名转不到坐标就跳过，不影响其他点
        console.error(`[RouteMapPage] geocode failed: ${name}`);
      }
    }
    return pts;
  }

  // 拿到地图控制器后打点、连线
  private async draw(pts: mapCommon.LatLng[]): Promise<void> {
    if (this.mapController === undefined) {
      return;
    }
    for (let i = 0; i < pts.length; i++) {
      const markerOpt: mapCommon.MarkerOptions = {
        position: pts[i],
        clickable: true,
        title: '第 ' + (i + 1) + ' 站'
      };
      await this.mapController.addMarker(markerOpt);
    }
    if (pts.length >= 2) {
      const lineOpt: mapCommon.MapPolylineOptions = {
        points: pts,
        clickable: true,
        width: 8
      };
      await this.mapController.addPolyline(lineOpt);
    }
  }

  build() {
    Column() {
      CommonHeader({
        title: '路线地图',
        showBack: true,
        onBack: () => {
          router.back();
        }
      })

      if (this.ready && this.mapOptions !== undefined) {
        MapComponent({ mapOptions: this.mapOptions, mapCallback: this.callback })
          .width('100%')
          .layoutWeight(1)
      } else {
        Column() {
          Text('地图加载中...')
            .fontSize(AppStyle.SUB_SIZE)
            .fontColor($r('app.color.text_secondary'))
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.bg_page'))
  }

  pageTransition() {
    PageTransitionEnter({ type: RouteType.Push, duration: AppStyle.DURATION_PAGE, curve: Curve.EaseOut })
      .slide(SlideEffect.Right)
      .opacity(0)
    PageTransitionExit({ type: RouteType.Push, duration: AppStyle.DURATION_PAGE, curve: Curve.EaseOut })
      .slide(SlideEffect.Left)
      .opacity(0)
    PageTransitionEnter({ type: RouteType.Pop, duration: AppStyle.DURATION_PAGE, curve: Curve.EaseOut })
      .slide(SlideEffect.Left)
      .opacity(0)
    PageTransitionExit({ type: RouteType.Pop, duration: AppStyle.DURATION_PAGE, curve: Curve.EaseOut })
      .slide(SlideEffect.Right)
      .opacity(0)
  }
}
