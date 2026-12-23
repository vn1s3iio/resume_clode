# solvepnp原理及代码实现

在coordsolver.cpp里

**左上、左下、右下、右上**

```
先用pnp解算了旋转矩阵和平移矩阵（包含z轴深度信息），然后通过转换得到敌方装甲板在自家机器人世界坐标系下的坐标和姿态（欧拉角）
/**
 * @brief PnP解算目标距离与位姿
 * 
 * @param points_pic 目标点,长度为4为装甲板模式,长度为5为大符模式
 * @param rmat_imu imu旋转矩阵
 * @param method PnP解算方法  SOLVEPNP_IPPE适合共面点
 * @return PnPInfo 
 */
PnPInfo CoordSolver::pnp(const std::vector<Point2f> &points_pic, const Eigen::Matrix3d &rmat_imu, enum TargetType type, int method=SOLVEPNP_IPPE)
{

    std::vector<Point3d> points_world;

    //长度为4进入装甲板模式

    //大于长宽比阈值使用大装甲板世界坐标
    if (type == BIG)
    {
        points_world = {
            {-0.1125,0.027,0},
            {-0.1125,-0.027,0},
            {0.1125,-0.027,0},
            {0.1125,0.027,0}};
    }
    else if (type == SMALL)
    {
        points_world = {
            {-0.066,0.027,0},
            {-0.066,-0.027,0},
            {0.066,-0.027,0},
            {0.066,0.027,0}};
    }
    Mat rvec;  // 旋转向量
    Mat rmat;  // 旋转矩阵
    Mat tvec;  // 平移向量
    Eigen::Matrix3d rmat_eigen;
    Eigen::Vector3d R_center_world = {0,-0.7,-0.05};
    Eigen::Vector3d tvec_eigen;
    Eigen::Vector3d coord_camera;

    solvePnP(points_world, points_pic, intrinsic, dis_coeff, rvec, tvec, false, method);
    // 输入：3D点 + 2D点 + 相机内参 + 畸变系数
    // 输出：旋转向量(rvec)和平移向量(tvec)

    PnPInfo result;
    Rodrigues(rvec,rmat);  // 将旋转向量转为3x3旋转矩阵
    cv2eigen(rmat, rmat_eigen);
    cv2eigen(tvec, tvec_eigen);
    
    if (type == BIG || type == SMALL) //装甲板
    {
        result.armor_cam = tvec_eigen;  // 将装甲板在以机器人本身为相机坐标系下的位置存入结果结构体
        result.armor_world = camToWorld(result.armor_cam, rmat_imu);  //将相机坐标系下的坐标转换为以机器人本身为世界坐标系下的坐标
        result.euler = rotationMatrixToEulerAngles(rmat_eigen);  // 将对方装甲板姿态的旋转矩阵转换为欧拉角（滚转、俯仰、偏航），可以判断装甲板的倾斜程度（是否面对我方）
    }
    else
    {  //能量机关
        result.armor_cam = tvec_eigen; 
        result.armor_world = camToWorld(result.armor_cam, rmat_imu);
        result.R_cam = (rmat_eigen * R_center_world) + tvec_eigen;
        result.R_world = camToWorld(result.R_cam, rmat_imu);
        Eigen::Matrix3d rmat_eigen_world = rmat_imu * (transform_ic.block(0, 0, 3, 3) * rmat_eigen);
        result.euler = rotationMatrixToEulerAngles(rmat_eigen_world);
        result.rmat = rmat_eigen_world;
    }
    
    return result;
}
```

```
相机转IMU，IMU原点补偿后，再转机器人世界坐标系（底盘）
/**
 * @brief 对方装甲板在我方机器人的相机坐标系位置转换至我方世界坐标系
 * @param point_camera 相机坐标系下坐标
 * @param rmat 由陀螺仪四元数解算出的旋转矩阵
 * @return 我方世界坐标系下敌方装甲板坐标
 * **/
Eigen::Vector3d CoordSolver::camToWorld(const Eigen::Vector3d &point_camera, const Eigen::Matrix3d &rmat)
{
    //升高维度
    Eigen::Vector4d point_camera_tmp;
    Eigen::Vector4d point_imu_tmp;
    Eigen::Vector3d point_imu;
    Eigen::Vector3d point_world;

	// 给3D点添加第4维(值为1)，构成齐次坐标
    point_camera_tmp << point_camera[0], point_camera[1], point_camera[2], 1;
    // 相机→IMU坐标转换
    point_imu_tmp = transform_ic * point_camera_tmp;
    // 去掉齐次坐标的第4维，得到IMU坐标系下的3D点
    point_imu << point_imu_tmp[0], point_imu_tmp[1], point_imu_tmp[2];
    // t_iw是世界坐标系原点在IMU坐标系中的位置,将点的坐标转换为相对于世界坐标系原点的向量,原点补偿
    point_imu -= t_iw;
    // IMU到世界坐标系的旋转矩阵*IMU坐标系中的位置
    return rmat * point_imu;
}
```

